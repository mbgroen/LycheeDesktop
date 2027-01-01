"""A pretend model of Anthropic and OpenAI, that costs nothing.

It answers with a few words, or when the question holds RUN[command]END asks to run that
command and then repeats what came out; WRITE[path] writes a file, CALL[] uses an extension; SHOW[]END gives a long answer with pictures in it. `seen` holds every request: path, headers, body."""
import json
import re
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

seen = []
fails = []                     # (status, words): what every question gets instead of an answer
SHOW = """Here is **a list**:

- one
- two

![picture](HERE/picture1.png) <img src="HERE/picture2.png"> and [a link](https://example.com/page)

```python
print("hello")
```

The end."""
WORDS = ["Hello ", "from ", "the ", "pretend ", "model."]


def flat(content):
    if isinstance(content, str):
        return content
    return " ".join(flat(p.get("text") or p.get("content") or "") for p in content or [] if isinstance(p, dict))


def wanted(messages):
    """(command to run or None, what the last command said or None)"""
    last = messages[-1]
    blocks = last["content"] if isinstance(last.get("content"), list) else []
    if last["role"] == "tool" or any(b.get("type") == "tool_result" for b in blocks):
        return None, flat(last["content"])
    for message in reversed(messages):
        if message["role"] == "user":
            found = re.search(r"(RUN|CALL|WRITE)\[(.*?)\]END", flat(message["content"]), re.S)
            return (found.groups() if found else None), None
    return None, None


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass

    def do_GET(self):
        seen.append((self.path, dict(self.headers), None))
        wrong = "wrong" in (self.headers.get("Authorization") or "") + (self.headers.get("x-api-key") or "")
        tools = {"object": "model", "supported_parameters": ["tools"], "created": 5}
        body = json.dumps({"error": {"message": "bad key"}} if wrong else {"object": "list", "data": [
            {"id": "test-model", **tools}, {"id": "test/free:free", "name": "Test: Free (free)", **tools},
            {"id": "test/other:free", "name": "Test: Other (free)", **tools}, {"id": "test/paid", **tools},
            {"id": "google/gemma-4-31b-it:free", "name": "Google: Gemma (free)", **tools, "created": 1, "architecture": {"input_modalities": ["text", "image"]}},
            {"id": "small/blind:free", "name": "Blind (free)", **tools, "created": 1, "architecture": {"input_modalities": ["text"]}}]}).encode()
        self.send_response(401 if wrong else 200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        seen.append((self.path, dict(self.headers), body))
        claude = self.path.startswith("/v1/messages")
        names = [t.get("name") or t["function"]["name"] for t in body.get("tools") or []]
        if fails:
            status, words = fails[0]
            self.send_response(status)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(json.dumps({"error": {"type": "error", "message": words}}).encode())
            return
        run, said = wanted(body["messages"])
        tool = None
        if run and names:
            ending = {"RUN": "shell", "WRITE": "write", "CALL": (run[1].split(" ")[0] if run[0] == "CALL" else "") or "lan"}[run[0]]
            tool = next(n for n in names if n.endswith(ending))
            values = json.dumps({"RUN": {"command": run[1]}, "WRITE": {"path": run[1], "content": "written"}, "CALL": json.loads(run[1].partition(" ")[2] or "{}") if run[0] == "CALL" else {}}[run[0]])
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.end_headers()
        words = ["RESULT<", said, ">"] if said is not None else WORDS
        if "LONG[]END" in flat(body["messages"][-1]["content"]):
            words = (("word " * 60 + "\n\n") * 12 + "```\n" + "code line\n" * 60 + "```\n").split(" ")
            words = [w + " " for w in words]
        if "SHOW[]END" in flat(body["messages"][-1]["content"]):
            words = re.findall(r"\S*\s*", SHOW.replace("HERE", "http://" + self.headers.get("Host", "")))
        for event in (self.anthropic if claude else self.openai)(tool, values if tool else None, words):
            name = f"event: {event['type']}\n" if claude else ""
            self.wfile.write(f"{name}data: {json.dumps(event)}\n\n".encode())
            self.wfile.flush()
            time.sleep(0.03 if len(words) < 100 else 0.01)
        if not claude:
            self.wfile.write(b"data: [DONE]\n\n")

    def openai(self, tool, values, words):
        def event(delta, end=None):
            return {"id": "x", "object": "chat.completion.chunk", "created": 1, "model": "test-model",
                    "choices": [{"index": 0, "delta": delta, "finish_reason": end}]}
        if tool:
            yield event({"role": "assistant", "tool_calls": [{"index": 0, "id": f"c{len(seen)}", "type": "function",
                                                              "function": {"name": tool, "arguments": values}}]})
        else:
            for word in words:
                yield event({"role": "assistant", "content": word})
        yield event({}, "tool_calls" if tool else "stop")

    def anthropic(self, tool, values, words):
        yield {"type": "message_start", "message": {"id": "m", "type": "message", "role": "assistant", "model": "test-model",
               "content": [], "stop_reason": None, "stop_sequence": None, "usage": {"input_tokens": 1, "output_tokens": 1}}}
        block = {"type": "tool_use", "id": f"t{len(seen)}", "name": tool, "input": {}} if tool else {"type": "text", "text": ""}
        yield {"type": "content_block_start", "index": 0, "content_block": block}
        for word in [values] if tool else words:
            yield {"type": "content_block_delta", "index": 0, "delta":
                   {"type": "input_json_delta", "partial_json": word} if tool else {"type": "text_delta", "text": word}}
        yield {"type": "content_block_stop", "index": 0}
        yield {"type": "message_delta", "delta": {"stop_reason": "tool_use" if tool else "end_turn", "stop_sequence": None},
               "usage": {"output_tokens": 5}}
        yield {"type": "message_stop"}


def start(address="127.0.0.1"):
    server = ThreadingHTTPServer((address, 0), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return f"http://{address}:{server.server_port}"
