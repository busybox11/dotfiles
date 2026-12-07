import base64
import hashlib
import json
import os
import sys

product_path = sys.argv[1]
app_dir = os.path.dirname(product_path)
with open(product_path, "r", encoding="utf-8") as f:
    product = json.load(f)

checksums = product.get("checksums")
if isinstance(checksums, dict):
    for rel_path in list(checksums.keys()):
        target = os.path.join(app_dir, "out", rel_path)
        if os.path.isfile(target):
            with open(target, "rb") as tf:
                digest = hashlib.sha256(tf.read()).digest()
            checksums[rel_path] = base64.b64encode(digest).decode("ascii").rstrip("=")
    with open(product_path, "w", encoding="utf-8") as f:
        json.dump(product, f, indent=2)
        f.write("\n")