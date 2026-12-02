#!/usr/bin/env python3
"""Builds PVPEAK.rbxlx from default.project.json, following Rojo's file conventions:
  *.server.luau -> Script, *.client.luau -> LocalScript, *.luau -> ModuleScript,
  folders -> Folder, init.luau -> folder becomes that script.
Supports the property types used in this project's project file."""
import json
import os
import sys
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

ENUMS = {"Technology": {"Legacy": 0, "Voxel": 1, "Compatibility": 2, "ShadowMap": 3, "Future": 4}}

ref_counter = [0]


def ref():
    ref_counter[0] += 1
    return "RBX%08X" % ref_counter[0]


def prop_xml(name, value):
    if name in ENUMS:
        return '<token name="%s">%d</token>' % (name, ENUMS[name][value])
    if isinstance(value, bool):
        return '<bool name="%s">%s</bool>' % (name, "true" if value else "false")
    if isinstance(value, (int, float)):
        return '<float name="%s">%s</float>' % (name, value)
    if isinstance(value, str):
        return '<string name="%s">%s</string>' % (name, escape(value))
    raise ValueError("unsupported property %s" % name)


def cdata(src):
    return "<![CDATA[" + src.replace("]]>", "]]]]><![CDATA[>") + "]]>"


def script_item(cls, name, source, children_xml=""):
    return (
        '<Item class="%s" referent="%s"><Properties>'
        '<string name="Name">%s</string>'
        '<ProtectedString name="Source">%s</ProtectedString>'
        "</Properties>%s</Item>" % (cls, ref(), escape(name), cdata(source), children_xml)
    )


def classify(filename):
    for suffix, cls in ((".server.luau", "Script"), (".client.luau", "LocalScript"), (".luau", "ModuleScript"),
                        (".server.lua", "Script"), (".client.lua", "LocalScript"), (".lua", "ModuleScript")):
        if filename.endswith(suffix):
            return cls, filename[: -len(suffix)]
    return None, None


def path_children(path):
    out = []
    for entry in sorted(os.listdir(path)):
        full = os.path.join(path, entry)
        if os.path.isdir(full):
            out.append(dir_item(full, entry))
        else:
            cls, name = classify(entry)
            if cls and name != "init":
                with open(full, encoding="utf-8") as f:
                    out.append(script_item(cls, name, f.read()))
    return "".join(out)


def dir_item(path, name):
    for init in ("init.server.luau", "init.client.luau", "init.luau"):
        p = os.path.join(path, init)
        if os.path.exists(p):
            cls, _ = classify(init)
            with open(p, encoding="utf-8") as f:
                return script_item(cls, name, f.read(), path_children(path))
    return '<Item class="Folder" referent="%s"><Properties><string name="Name">%s</string></Properties>%s</Item>' % (
        ref(), escape(name), path_children(path))


def node_item(name, node):
    cls = node.get("$className", "Folder")
    if "$path" in node and "$className" not in node:
        return dir_item(os.path.join(ROOT, node["$path"]), name)
    props = ['<string name="Name">%s</string>' % escape(name)]
    for k, v in node.get("$properties", {}).items():
        props.append(prop_xml(k, v))
    children = []
    if "$path" in node:
        children.append(path_children(os.path.join(ROOT, node["$path"])))
    for k, v in node.items():
        if not k.startswith("$"):
            children.append(node_item(k, v))
    return '<Item class="%s" referent="%s"><Properties>%s</Properties>%s</Item>' % (
        cls, ref(), "".join(props), "".join(children))


def main():
    with open(os.path.join(ROOT, "default.project.json")) as f:
        project = json.load(f)
    tree = project["tree"]
    items = [node_item(k, v) for k, v in tree.items() if not k.startswith("$")]
    xml = ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
           'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
           'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
           + "".join(items) + "</roblox>")
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "PVPEAK.rbxlx")
    with open(out, "w", encoding="utf-8") as f:
        f.write(xml)
    print("wrote", out, len(xml), "bytes,", ref_counter[0], "instances")


if __name__ == "__main__":
    main()
