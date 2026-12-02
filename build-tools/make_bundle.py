#!/usr/bin/env python3
"""Writes manifest.json: the list of game scripts the PVPEAK Updater Studio plugin downloads.
Each entry: {"path": "ServerScriptService/Server/Main", "class": "Script", "file": "src/server/Main.server.luau"}"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLASSES = ((".server.luau", "Script"), (".client.luau", "LocalScript"), (".luau", "ModuleScript"))


def classify(name):
    for suffix, cls in CLASSES:
        if name.endswith(suffix):
            return cls, name[: -len(suffix)]
    return None, None


def walk_dir(fs_path, game_path, out):
    for entry in sorted(os.listdir(fs_path)):
        full = os.path.join(fs_path, entry)
        if os.path.isdir(full):
            walk_dir(full, game_path + "/" + entry, out)
        else:
            cls, name = classify(entry)
            if cls:
                out.append({"path": game_path + "/" + name, "class": cls, "file": os.path.relpath(full, ROOT)})


def walk_node(name, node, game_path, out, roots):
    path = name if not game_path else game_path + "/" + name
    if "$path" in node:
        walk_dir(os.path.join(ROOT, node["$path"]), path, out)
        roots.append(path)
    for k, v in node.items():
        if not k.startswith("$"):
            walk_node(k, v, path, out, roots)


def main():
    with open(os.path.join(ROOT, "default.project.json")) as f:
        tree = json.load(f)["tree"]
    scripts, roots = [], []
    for k, v in tree.items():
        if not k.startswith("$"):
            walk_node(k, v, "", scripts, roots)
    bundle = {"roots": roots, "scripts": scripts}
    with open(os.path.join(ROOT, "manifest.json"), "w", encoding="utf-8") as f:
        json.dump(bundle, f, indent=1)
        f.write("\n")
    print("manifest.json:", len(scripts), "scripts, roots:", roots)


if __name__ == "__main__":
    main()
