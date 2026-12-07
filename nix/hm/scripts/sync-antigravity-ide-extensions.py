import json
import os
import sys
import tempfile

ext_dir = sys.argv[1]
ext_json_path = os.path.join(ext_dir, "extensions.json")
immutable_path = os.path.join(ext_dir, ".extensions-immutable.json")
obsolete_path = os.path.join(ext_dir, ".obsolete")


def read_json(path, default):
    try:
        with open(path, "r", encoding="utf-8") as f:
            return json.load(f)
    except (FileNotFoundError, json.JSONDecodeError, OSError):
        return default


def write_json_atomic(path, data):
    fd, tmp = tempfile.mkstemp(dir=ext_dir, prefix=".tmp-")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(data, f, separators=(",", ":"))
        os.chmod(tmp, 0o644)
        os.replace(tmp, path)
    except Exception:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


existing = read_json(ext_json_path, [])
if not isinstance(existing, list):
    existing = []

kept = []
by_id = {}
for entry in existing:
    if not isinstance(entry, dict):
        continue
    rel = entry.get("relativeLocation")
    ident = (entry.get("identifier") or {}).get("id")
    if not rel or not ident:
        continue
    if not os.path.isfile(os.path.join(ext_dir, rel, "package.json")):
        continue
    ident_lower = ident.lower()
    if ident_lower not in by_id:
        by_id[ident_lower] = entry
        kept.append(entry)

desired_rels = []
immutable = read_json(immutable_path, [])
if isinstance(immutable, list):
    for entry in immutable:
        if isinstance(entry, dict) and entry.get("relativeLocation"):
            desired_rels.append(entry["relativeLocation"])
if os.path.isfile(os.path.join(ext_dir, "haikalllp.matugen-theme", "package.json")):
    desired_rels.append("haikalllp.matugen-theme")

changed_ext = len(kept) != len(existing)
for rel in desired_rels:
    pkg_path = os.path.join(ext_dir, rel, "package.json")
    if not os.path.isfile(pkg_path):
        continue
    pkg = read_json(pkg_path, {})
    pub = pkg.get("publisher")
    name = pkg.get("name")
    version = pkg.get("version")
    if not (pub and name and version):
        continue
    ident_lower = f"{pub}.{name}".lower()
    if ident_lower in by_id:
        continue
    full_path = os.path.join(ext_dir, rel)
    entry = {
        "identifier": {"id": ident_lower},
        "version": version,
        "location": {
            "$mid": 1,
            "fsPath": full_path,
            "path": full_path,
            "scheme": "file",
        },
        "relativeLocation": rel,
    }
    by_id[ident_lower] = entry
    kept.append(entry)
    changed_ext = True

if changed_ext or not os.path.isfile(ext_json_path):
    write_json_atomic(ext_json_path, kept)

obsolete = read_json(obsolete_path, {})
if isinstance(obsolete, dict) and obsolete:
    changed_obs = False
    for entry in kept:
        ident = (entry.get("identifier") or {}).get("id", "").lower()
        version = entry.get("version")
        if ident and version:
            key = f"{ident}-{version}"
            if key in obsolete:
                del obsolete[key]
                changed_obs = True
    if changed_obs:
        write_json_atomic(obsolete_path, obsolete)