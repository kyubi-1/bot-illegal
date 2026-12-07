#!/usr/bin/env python3
"""Assemble Platine.rbxlx (fichier de place Roblox) à partir des scripts de src/.

Usage : python3 build_place.py
Ouvre ensuite Platine.rbxlx dans Roblox Studio.
"""
import os
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, "src")
_ref = 0


def ref():
    global _ref
    _ref += 1
    return "RBX%08X" % _ref


def cdata(text):
    return "<![CDATA[" + text.replace("]]>", "]]]]><![CDATA[>") + "]]>"


def item(cls, name, children="", source=None):
    props = '<string name="Name">%s</string>' % escape(name)
    if source is not None:
        props += '<ProtectedString name="Source">%s</ProtectedString>' % cdata(source)
    return '<Item class="%s" referent="%s"><Properties>%s</Properties>%s</Item>\n' % (cls, ref(), props, children)


def script(path):
    """Fichier .luau -> Script, LocalScript ou ModuleScript selon son suffixe (convention Rojo)."""
    base = os.path.basename(path)
    with open(path, encoding="utf-8") as f:
        src = f.read()
    if base.endswith(".server.luau"):
        return item("Script", base[: -len(".server.luau")], source=src)
    if base.endswith(".client.luau"):
        return item("LocalScript", base[: -len(".client.luau")], source=src)
    return item("ModuleScript", base[: -len(".luau")], source=src)


def folder(name, directory):
    kids = "".join(script(os.path.join(directory, f)) for f in sorted(os.listdir(directory)) if f.endswith(".luau"))
    return item("Folder", name, kids)


def main():
    body = item("ReplicatedStorage", "ReplicatedStorage", folder("Platine", os.path.join(SRC, "shared")))
    body += item("ServerScriptService", "ServerScriptService", folder("Platine", os.path.join(SRC, "server")))
    body += item(
        "StarterPlayer",
        "StarterPlayer",
        item("StarterPlayerScripts", "StarterPlayerScripts", script(os.path.join(SRC, "client", "PlatineUI.client.luau"))),
    )
    out = os.path.join(ROOT, "Platine.rbxlx")
    with open(out, "w", encoding="utf-8") as f:
        f.write('<roblox version="4">\n' + body + "</roblox>\n")
    print("Écrit :", out)


if __name__ == "__main__":
    main()
