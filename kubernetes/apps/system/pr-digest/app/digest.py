import json
import os
import urllib.parse
import urllib.request

forgejo = os.environ["FORGEJO_URL"]
query = urllib.parse.urlencode({"state": "open", "type": "pulls", "owner": "dave", "limit": 50})
req = urllib.request.Request(
    f"{forgejo}/api/v1/repos/issues/search?{query}",
    headers={"Authorization": f"token {os.environ['FORGEJO_TOKEN']}"},
)
with urllib.request.urlopen(req, timeout=30) as resp:
    prs = [pr for pr in json.load(resp) if not pr.get("draft")]

if not prs:
    print("no open PRs")
    raise SystemExit(0)

lines = [f"{pr['repository']['name']}: {pr['title']}" for pr in prs[:5]]
if len(prs) > 5:
    lines.append(f"... +{len(prs) - 5} more")

data = urllib.parse.urlencode({
    "token": os.environ["PUSHOVER_TOKEN"],
    "user": os.environ["PUSHOVER_USER_KEY"],
    "title": f"{len(prs)} open PR(s)",
    "message": "\n".join(lines),
    "url": "https://git.altena.io/pulls",
}).encode()
urllib.request.urlopen("https://api.pushover.net/1/messages.json", data, timeout=30)
print(f"sent digest for {len(prs)} PRs")
