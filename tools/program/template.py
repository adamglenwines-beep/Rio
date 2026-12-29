#!/usr/bin/env python3
"""EXE1: fetches the one file of Godot's export templates that a program is made from (30 to 40 MB of 1.35 GB), and checks it against its sum.
   python3 tools/program/template.py windows|linux FOLDER
The sums were taken on 29 Dec 2026 from the whole file of Godot 4.8-stable, itself checked against Godot's own SHA512-SUMS.txt."""
import hashlib
import os
import sys
import urllib.request
import zlib

URL = "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz"
PARTS = {                                           # its name, the first and last byte in that file, the sum once unpacked (make_program.ps1 has the same ones)
    "windows": ("windows_release_x86_64.exe", 1313683759, 1351034594,
                "6bbdc992fb55e3a318fc557a9db7df25a7255052588abaf1baf11e16218c14e6a8389431e80397306926504fc7dd5d585b5ba97153aee69e5505b2e4d7ae4a0d"),
    "linux": ("linux_release.x86_64", 818517778, 848789083,
              "99a8b13e67aac2ff408fb51efb272c9bab3508f9916f8c3b355cd10fe19e127a20328d2c7dd13c0dc14dd8dcd6d34068f58f37a8c1ab940ba7afacbff7e176bf"),
}
name, first, last, want = PARTS[sys.argv[1]]
to = os.path.join(sys.argv[2], name)
if not (os.path.exists(to) and hashlib.sha512(open(to, "rb").read()).hexdigest() == want):
    os.makedirs(sys.argv[2], exist_ok=True)
    with urllib.request.urlopen(urllib.request.Request(URL, headers={"Range": "bytes=%d-%d" % (first, last)})) as r:
        if r.status != 206:
            sys.exit("template.py: the server did not send the part that was asked for")
        got = zlib.decompress(r.read(), -15)
    if hashlib.sha512(got).hexdigest() != want:
        sys.exit("template.py: what came is not Godot's file: its sum is another one")
    with open(to, "wb") as f:
        f.write(got)
    os.chmod(to, 0o755)
print("The template is there:", to)
