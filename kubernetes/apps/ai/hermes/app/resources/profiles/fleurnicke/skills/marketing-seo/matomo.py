#!/usr/bin/env python3
"""Matomo Reporting API. Usage: matomo.py <Module.method> [key=value ...]
Example: matomo.py VisitsSummary.get period=week date=last8"""
import json
import os
import sys
import urllib.parse
import urllib.request

try:
    with open("/opt/data/profiles/fleurnicke/.env") as fh:
        for line in fh:
            key, _, value = line.rstrip("\n").partition("=")
            if key.startswith("MATOMO_") and value:
                os.environ.setdefault(key, value)
except OSError:
    pass

missing = [name for name in ("MATOMO_URL", "MATOMO_SITE_ID", "MATOMO_TOKEN") if not os.environ.get(name)]
if missing:
    sys.exit("Matomo is not connected: " + ", ".join(missing) + " not set")

params = {
    "module": "API",
    "method": sys.argv[1],
    "idSite": os.environ["MATOMO_SITE_ID"],
    "format": "JSON",
    "token_auth": os.environ["MATOMO_TOKEN"],
}
params.update(arg.split("=", 1) for arg in sys.argv[2:])
data = urllib.parse.urlencode(params).encode()
with urllib.request.urlopen(f"{os.environ['MATOMO_URL']}/index.php", data, timeout=60) as resp:
    print(json.dumps(json.load(resp), indent=1, ensure_ascii=False))
