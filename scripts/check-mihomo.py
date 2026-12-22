#!/usr/bin/env python3
"""Check both YAMLs with Mihomo and compare the published rules to expanded Xray."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import subprocess
import tempfile

import yaml


def read_provider(item, root, mihomo):
    name, provider = item
    path = root / name
    subprocess.run(["curl", "-fsSL", "--retry", "3", "--max-time", "30",
                    "-o", str(path), provider["url"]], check=True)
    if provider["format"] == "mrs":
        decoded = path.with_suffix(".txt")
        subprocess.run([mihomo, "convert-ruleset", "ipcidr", "mrs", str(path), str(decoded)], check=True)
        return decoded.read_text().splitlines()
    types = {"DOMAIN": "full", "DOMAIN-SUFFIX": "domain", "DOMAIN-REGEX": "regexp", "DOMAIN-KEYWORD": "keyword"}
    entries = []
    for line in path.read_text().splitlines():
        kind, value = line.split(",", 1)
        entries.append(f"{types[kind]}:{value}")
    return entries


def compare_rules(panel, lists, xray):
    # Geo tags may predate the generated files. Check each group, including
    # DNS, against the actual Xray expansion, independent of the chosen pin.
    providers = panel["rule-providers"]
    if panel["rules"][-1:] != ["MATCH,PROXY"]:
        raise ValueError("Missing Mihomo proxy fallback")
    actions = {"REJECT": "block", "PROXY": "proxy", "DIRECT": "direct"}
    groups = []
    for route in panel["rules"][:-1]:
        kind, name, action = route.split(",")
        if kind != "RULE-SET":
            raise ValueError(f"Unexpected Mihomo rule: {route}")
        field = "ip" if providers[name]["behavior"] == "ipcidr" else "domain"
        tag = actions[action]
        if not groups or groups[-1][:2] != (field, tag):
            groups.append((field, tag, set()))
        groups[-1][2].update(lists[name])
    for (field, tag, entries), rule in zip(groups, xray["routing"]["rules"][:-1], strict=True):
        if rule["outboundTag"] != tag or entries != set(rule[field]):
            raise ValueError(f"Mihomo {tag} {field} rules differ from expanded Xray")
    domestic = {item for key in panel["dns"]["nameserver-policy"]
                for item in lists[key.removeprefix("rule-set:")]}
    if domestic != set(xray["dns"]["servers"][0]["domains"]):
        raise ValueError("Mihomo domestic DNS rules differ from expanded Xray")


def check(directory, expanded, mihomo):
    panel = yaml.safe_load((directory / "template_remnawave.yaml").read_text())
    manual = yaml.safe_load((directory / "default.yaml").read_text())
    for key in ("dns", "hosts", "rules", "rule-providers"):
        if panel[key] != manual[key]:
            raise ValueError(f"Mihomo profiles disagree on {key}")
    # Simulate Remnawave injection without any real subscriber credentials.
    panel["proxies"].append({"name": "fixture", "type": "socks5", "server": "127.0.0.1", "port": 1080})
    for group in panel["proxy-groups"]:
        if group.pop("remnawave", {}).get("include-proxies", True):
            group.setdefault("proxies", []).append("fixture")
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        injected = root / "injected.yaml"
        injected.write_text(yaml.safe_dump(panel, sort_keys=False))
        for path in (directory / "default.yaml", injected):
            subprocess.run([mihomo, "-t", "-d", tmp, "-f", str(path.resolve())], check=True)

        providers = panel["rule-providers"]
        with ThreadPoolExecutor(max_workers=5) as pool:
            lists = dict(zip(providers, pool.map(lambda item: read_provider(item, root, mihomo), providers.items())))
        if not all(lists.values()):
            raise ValueError("Empty Mihomo rule provider")

        compare_rules(panel, lists, json.loads(expanded.read_text()))
        print(f"Verified {len(lists)} Mihomo providers against expanded Xray")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--expanded", type=Path, required=True)
    parser.add_argument("--mihomo", default="mihomo")
    args = parser.parse_args()
    check(args.directory, args.expanded, args.mihomo)
