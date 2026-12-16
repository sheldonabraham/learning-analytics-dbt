"""Write docs/lineage.md: a Mermaid lineage diagram built from dbt's manifest.

Run after `dbt parse` (or any dbt command that writes target/manifest.json):

    python scripts/make_lineage_mermaid.py

Draws sources, seeds, models and snapshots grouped by layer, with an arrow for
every ref() or source() dependency. Tests are left out. GitHub renders the
Mermaid block in the README and in docs/lineage.md.
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MANIFEST = ROOT / "target" / "manifest.json"
OUTPUT = ROOT / "docs" / "lineage.md"

LAYERS = [
    ("sources", "OULAD sources (CSV)"),
    ("staging", "Staging (views)"),
    ("intermediate", "Intermediate (views)"),
    ("marts", "Marts (tables)"),
    ("other", "Seed and snapshot (demo)"),
]


def layer_of(node: dict) -> str:
    if node["resource_type"] == "source":
        return "sources"
    if node["resource_type"] in ("seed", "snapshot"):
        return "other"
    folder = node["fqn"][1] if len(node["fqn"]) > 2 else ""
    return folder if folder in ("staging", "intermediate", "marts") else "other"


def main() -> None:
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    project = manifest["metadata"]["project_name"]

    nodes = {
        uid: n
        for uid, n in {**manifest["nodes"], **manifest["sources"]}.items()
        if n["resource_type"] in ("model", "seed", "snapshot", "source")
        and n["package_name"] == project
    }
    ids = {uid: f"n{i}" for i, uid in enumerate(sorted(nodes))}

    lines = ["flowchart LR"]
    for layer, title in LAYERS:
        members = sorted(
            (uid for uid, n in nodes.items() if layer_of(n) == layer),
            key=lambda uid: nodes[uid]["name"],
        )
        if not members:
            continue
        lines.append(f'  subgraph {layer}["{title}"]')
        for uid in members:
            n = nodes[uid]
            shape = ('[("{}")]' if n["resource_type"] == "source" else '["{}"]').format(n["name"])
            lines.append(f"    {ids[uid]}{shape}")
        lines.append("  end")

    edges = sorted(
        (ids[parent], ids[uid])
        for uid, n in nodes.items()
        if n["resource_type"] != "source"
        for parent in n.get("depends_on", {}).get("nodes", [])  # seeds have none
        if parent in nodes
    )
    lines += [f"  {a} --> {b}" for a, b in edges]

    model_count = sum(n["resource_type"] == "model" for n in nodes.values())
    source_count = sum(n["resource_type"] == "source" for n in nodes.values())
    OUTPUT.write_text(
        "# Lineage\n\n"
        "Generated from `target/manifest.json` by `scripts/make_lineage_mermaid.py`; "
        "do not edit by hand. "
        f"{source_count} sources, {model_count} models, {len(edges)} dependencies. "
        "For the interactive version, run `dbt docs generate` then `dbt docs serve`.\n\n"
        "```mermaid\n" + "\n".join(lines) + "\n```\n",
        encoding="utf-8",
    )
    print(f"Wrote {OUTPUT.relative_to(ROOT)}: {len(nodes)} nodes, {len(edges)} edges")


if __name__ == "__main__":
    main()
