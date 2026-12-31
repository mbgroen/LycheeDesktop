"""The answer of the model, made ready for the window. No Qt, so tests can use it alone.

What a model writes is not to be trusted: it may repeat something from a file made by someone
else. Qt's Markdown would fetch a picture from the internet by itself, and with that send
whatever is in its address. So pictures and HTML never reach it as such.
"""
import re

JOINER = "\u2060"              # invisible, and enough to make it plain text
# Characters that change how text looks without being seen: right-to-left tricks, controls
HIDDEN = re.compile("[\u200b-\u200f\u202a-\u202e\u2060-\u2069\ufeff\x00-\x08\x0b-\x1f\x7f-\x9f]")
FENCE = re.compile(r"^(\s*)(`{3,}|~{3,})\s*([\w+#.-]*)[^`]*$")
GOES_ON = re.compile(r"^(\s+\S|\s*([-*+]|\d+[.)])\s)")          # belongs to the list above it


def harmless(text):
    """Markdown without pictures and HTML."""
    return re.sub(r"<(?=[A-Za-z/!?])", "<" + JOINER, text.replace("![", "!" + JOINER + "["))


def shown(text):
    """A command or file as it really is: what cannot be seen becomes visible."""
    return HIDDEN.sub(lambda m: "\\u%04x" % ord(m.group()), text.replace("\r\n", "\n"))


def blocks(text):
    """The answer in pieces, as (kind, text): paragraphs as "text", code as "code". While an
    answer is made only the last piece changes, so only that is drawn again."""
    out, lines, fence, indent = [], [], None, 0

    def end(kind):
        piece = "\n".join(lines).strip("\n")
        if piece.strip():
            out.append((kind, piece))
        lines.clear()

    for line in text.split("\n"):
        mark = FENCE.match(line)
        if fence:
            if mark and mark.group(2).startswith(fence) and not mark.group(3):
                end("code")
                fence = None
            else:
                lines.append(line[min(indent, len(line) - len(line.lstrip())):])
        elif mark:
            end("text")
            indent, fence = len(mark.group(1)), mark.group(2)
        else:
            if lines and not lines[-1].strip() and line.strip() and not GOES_ON.match(line):
                end("text")
            lines.append(line)
    end("code" if fence else "text")
    return out
