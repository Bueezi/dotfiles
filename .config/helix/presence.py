# Discord "Playing Helix": Helix writes the open file's path to stdin. Client id and icons: presence.hx's
import json, os, select, socket, struct, sys, time

CLIENT_ID = "1173288863217766421"
ICONS = dict(h="c", cc="cpp", hpp="cpp", py="python", rs="rust", sh="shell", fish="shell", scm="scheme",
             md="markdown", yml="yaml", jsx="js", tsx="ts", scss="css")
ICONS |= {n: n for n in "c cpp css go html java js json lua nix swift tex toml ts typst xml yaml zig".split()}
start, path, sock = int(time.time()), "", None

def send(op, data):
    data = json.dumps(data).encode()
    sock.sendall(struct.pack("<ii", op, len(data)) + data)

def connect():
    global sock
    for i in range(10):
        sock = socket.socket(socket.AF_UNIX)
        sock.settimeout(2)
        try:
            sock.connect(f"{os.environ.get('XDG_RUNTIME_DIR', '/tmp')}/discord-ipc-{i}")
            send(0, {"v": 1, "client_id": CLIENT_ID})
            if sock.recv(4096):
                return True
        except OSError:
            pass
        sock.close()
    sock = None
    return False

def update():
    name, folder = os.path.basename(path), os.path.basename(os.path.dirname(path))
    icon = ICONS.get(name.rpartition(".")[2].lower(), "helix")
    send(1, {"cmd": "SET_ACTIVITY", "nonce": str(time.time()), "args": {"pid": os.getppid(), "activity": {
        "details": f"Editing {name}"[:128], "state": f"In {folder}"[:128], "timestamps": {"start": start},
        "assets": {"large_image": icon, "small_image": "helix"}}}})

while True:
    ready, _, _ = select.select([sys.stdin] + ([sock] if sock else []), [], [], 15)
    fresh = False
    if sys.stdin in ready:
        line = os.read(0, 65536).decode(errors="replace")
        if not line:
            break   # Helix quit
        path, fresh = line.strip().split("\n")[-1], True
    try:
        if sock in ready and not sock.recv(65536):
            raise OSError
        if path and (sock and fresh or not sock and connect()):
            update()
    except OSError:
        sock = None   # Discord quit: tried again every 15 s
