#!/usr/bin/env python3
"""Resolve the latest official installer of each app in apps.txt from the winget-pkgs manifests
(github.com/microsoft/winget-pkgs, MIT): URL, installer type and silent switch.
Output: installers.tsv (id, type, silent switch, url). Used by tools/compat/run-tests.sh.
Usage: python3 resolve.py apps.txt > installers.tsv   (set GITHUB_TOKEN to avoid the 60/h API limit)"""
import json, os, re, sys, urllib.request
import yaml

API = "https://api.github.com/repos/microsoft/winget-pkgs/contents/manifests/"
RAW = "https://raw.githubusercontent.com/microsoft/winget-pkgs/master/manifests/"
DEFAULT_SILENT = {
    "nullsoft": "/S",
    "inno": "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-",
    "msi": "/qn /norestart",
    "wix": "/qn /norestart",
    "burn": "/quiet /norestart",
}


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "rok-compat"})
    if "api.github.com" in url and os.environ.get("GITHUB_TOKEN"):
        req.add_header("Authorization", "Bearer " + os.environ["GITHUB_TOKEN"])
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read().decode("utf-8", "replace")


def vkey(v):
    return [int(p) if p.isdigit() else -1 for p in re.split(r"[.\-+]", v)]


def resolve(pkg):
    path = pkg[0].lower() + "/" + pkg.replace(".", "/")
    entries = json.loads(get(API + path))
    versions = [e["name"] for e in entries if e["type"] == "dir" and re.match(r"^\d", e["name"])]
    ver = max(versions, key=vkey)
    m = yaml.safe_load(get(f"{RAW}{path}/{ver}/{pkg}.installer.yaml"))
    top_type = m.get("InstallerType", "")
    top_sw = (m.get("InstallerSwitches") or {})
    best = None
    for ins in m["Installers"]:
        arch = ins.get("Architecture")
        scope = ins.get("Scope", "")
        t = ins.get("InstallerType", top_type)
        if t in ("msix", "appx", "portable", "zip") and best:
            continue
        score = {"x64": 3, "x86": 2, "neutral": 1}.get(arch, 0) + (1 if scope != "user" else 0)
        score += 0 if t in ("msix", "appx") else 5
        if best is None or score > best[0]:
            best = (score, ins, t)
    _, ins, t = best
    sw = (ins.get("InstallerSwitches") or {}).get("Silent") or top_sw.get("Silent") or DEFAULT_SILENT.get(t, "")
    return ver, t, sw, ins["InstallerUrl"]


for line in open(sys.argv[1], encoding="utf-8"):
    pkg = line.split("#")[0].strip()
    if not pkg:
        continue
    try:
        ver, t, sw, url = resolve(pkg)
        print(f"{pkg}\t{ver}\t{t}\t{sw}\t{url}")
    except Exception as e:  # keep going; the test lists it as "not resolved"
        print(f"{pkg}\t?\t?\t?\t{e}")
    sys.stdout.flush()
