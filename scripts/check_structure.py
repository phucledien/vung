#!/usr/bin/env python3
"""Check actual package dependencies and repository-local Markdown links."""
import json
from pathlib import Path
import re
import subprocess

root = Path(__file__).resolve().parents[1]
manifest = json.loads(subprocess.check_output(
    ["swift", "package", "--package-path", str(root), "dump-package"], text=True
))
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
for document in root.rglob("*.md"):
    if any(part.startswith(".") for part in document.relative_to(root).parts):
        continue
    for target in re.findall(r"\[[^\]]*\]\(([^)]+)\)", document.read_text()):
        if "://" in target or target.startswith("#"):
            continue
        destination = target.split("#", 1)[0]
        assert (document.parent / destination).exists(), f"Broken link: {document}: {target}"
        checked += 1
print(f"Production dependency boundaries valid; {checked} local documentation links resolved.")
