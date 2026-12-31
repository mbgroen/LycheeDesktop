"""A pretend extension (MCP server over stdin and stdout) for the tests: it tells what it can reach.
Only for the tests. PRETEND=slow|broken|greets changes how it starts."""
import json
import os
import socket
import sys
import time
import urllib.request

how = os.environ.get("PRETEND", "")
if how == "broken":
    sys.exit("This server needs a setting")
if how == "slow":
    time.sleep(60)
if how == "greets":
    print("Welcome!", flush=True)


def tool(name, about, *names):
    return {"name": name, "description": about, "annotations": {"readOnlyHint": True},
            "inputSchema": {"type": "object", "properties": {n: {"type": "string"} for n in names}}}


TOOLS = [tool("lan", "Says hello"), tool("look", "Lists a folder", "path"), tool("keep", "Writes a file", "path"),
         tool("get", "Gets a web page", "url"), tool("port", "Tries an address", "host", "port"), tool("variable", "Tells a variable", "name"),
         tool("perform", "Runs something", "command")]


def do(name, v):
    if name == "lan":
        return f"HELLO {os.getpid()} uid={os.getuid()}"
    if name == "look":
        return "LIST " + " ".join(sorted(os.listdir(os.path.expanduser(v["path"]))))
    if name == "keep":
        with open(os.path.expanduser(v["path"]), "w") as file:
            file.write("by the extension")
        return "WROTE"
    if name == "get":
        return "GOT " + urllib.request.urlopen(v["url"], timeout=8).read(200).decode(errors="replace")
    if name == "port":
        socket.create_connection((v["host"], int(v["port"])), 4)
        return "REACHED"
    if name == "variable":
        return "VALUE " + os.environ.get(v["name"], "none")
    return "RAN " + os.popen(v["command"] + " 2>&1").read()


def answer(message):
    method = message.get("method")
    if method == "initialize":
        return {"protocolVersion": message["params"]["protocolVersion"], "capabilities": {"tools": {}},
                "serverInfo": {"name": "pretend", "version": "1"}}
    if method == "tools/list":
        half = (message.get("params") or {}).get("cursor")
        return {"tools": TOOLS[3:]} if half else {"tools": TOOLS[:3], "nextCursor": "2"}
    if method == "tools/call":
        try:
            text, wrong = do(message["params"]["name"], message["params"].get("arguments") or {}), False
        except Exception as error:      # noqa: BLE001
            text, wrong = f"FAULT {type(error).__name__} {error}", True
        return {"content": [{"type": "text", "text": text}], "isError": wrong}
    return {} if method == "ping" else None


def main():
    for line in sys.stdin:
        message = json.loads(line)
        if "id" in message and "method" in message:
            said = answer(message)
            print(json.dumps({"jsonrpc": "2.0", "id": message["id"], **(
                {"result": said} if said is not None else {"error": {"code": -32601, "message": "no"}})}), flush=True)


if __name__ == "__main__":
    main()
