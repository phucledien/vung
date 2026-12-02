#!/usr/bin/env python3
"""Check actual package dependencies and repository-local Markdown links."""
import json
import os
from pathlib import Path
import re
import subprocess

root = Path(__file__).resolve().parents[1]


def load_manifest(directory):
    return json.loads(subprocess.check_output(
        ["swift", "package", "--package-path", str(directory), "dump-package"], text=True
    ))


manifest = load_manifest(root)
assert manifest["dependencies"] == [], "Production package gained an external dependency"
targets = {target["name"]: target for target in manifest["targets"]}
products = {product["name"]: product["targets"] for product in manifest["products"]}
for product in ["VungLogic", "VungLayout", "VungFlow", "VungMotion"]:
    assert products[product] == [product], f"{product} must be independently selectable"
for name, target in targets.items():
    if target["type"] == "test":
        continue
    pending = [name]
    visited = set()
    while pending:
        current = pending.pop()
        if current in visited:
            continue
        visited.add(current)
        assert current in targets, f"Unknown production dependency: {current}"
        assert not any(word in current.lower() for word in ["lean", "smt", "explorer", "verification", "cli"]), current
        for dependency in targets[current]["dependencies"]:
            assert "byName" in dependency, f"Unexpected dependency kind: {dependency}"
            pending.append(dependency["byName"][0])
    for example in ["VungModalExample", "VungWorkbenchExample"]:
        if name != example:
            assert example not in visited, f"{example} leaked into {name}"

checked = 0
guides = set()
documents = []
for directory, subdirs, files in os.walk(root):
    subdirs[:] = [name for name in subdirs if not name.startswith(".") and name != "DerivedData"]
    folder = Path(directory)
    documents.extend(folder / name for name in files if name.endswith(".md"))
    if "Package.swift" in files:
        package = manifest if folder == root else load_manifest(folder)
        for target in package["targets"]:
            if target["type"] in {"regular", "executable"}:
                source = folder / (target.get("path") or f"Sources/{target['name']}")
                guides.add(source / "README.md")

links = {}
for document in documents:
    links[document] = set()
    for target in re.findall(r"\[[^\]]*\]\(([^)]+)\)", document.read_text()):
        if "://" in target or target.startswith("#"):
            continue
        destination = target.split("#", 1)[0]
        path = (document.parent / destination).resolve()
        assert path.exists(), f"Broken link: {document}: {target}"
        links[document].add(path)
        checked += 1

reachable = set()
pending = [root / "README.md"]
while pending:
    document = pending.pop()
    if document not in reachable:
        reachable.add(document)
        pending.extend(links.get(document, ()))
for guide in sorted(guides):
    assert guide.is_file(), f"Missing package source guide: {guide}"
    assert guide in reachable, f"No link path from README.md to {guide}"
print(f"Production boundaries valid. {len(guides)} package guides reachable, {checked} local links resolved.")
