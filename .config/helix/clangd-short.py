# clangd with shortened completion labels: Helix makes the menu as wide as the longest one
import json, subprocess, sys

MAX = 40
server = subprocess.Popen(["clangd", *sys.argv[1:]], stdout=subprocess.PIPE)
out = sys.stdout.buffer
while True:
    size = None
    while (line := server.stdout.readline()).strip():
        name, _, value = line.partition(b":")
        if name.lower() == b"content-length":
            size = int(value)
    if size is None:
        break
    body = server.stdout.read(size)
    if b'"items":[{' in body:
        message = json.loads(body)
        result = message.get("result")
        if isinstance(result, dict):
            for item in result.get("items", []):
                if len(item.get("label", "")) > MAX:
                    item["label"] = item["label"][:MAX - 1] + "…"
            body = json.dumps(message).encode()
    out.write(b"Content-Length: %d\r\n\r\n" % len(body) + body)
    out.flush()
sys.exit(server.wait())
