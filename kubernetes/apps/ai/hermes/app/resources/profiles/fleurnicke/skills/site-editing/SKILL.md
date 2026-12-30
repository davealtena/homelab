---
name: site-editing
description: "Edit fleurnicke.nl through the WordPress REST API: staging first, live after Fleur approves. Pages, posts, photos and alt texts, with the wp.py helper."
version: 1.0.0
author: dave
license: MIT
metadata:
  hermes:
    tags: [wordpress, staging, content]
---

# Site editing

Helper: `python3 /opt/data/profiles/fleurnicke/skills/site-editing/wp.py <staging|live> <GET|POST|DELETE> <path> [json-file|-]` and `... <staging|live> upload <file>`, plus `wp.py live-request` and `wp.py live-approve` for the approval gate. Credentials come from the environment (Editor user `fleurnicke-agent`, application password). You are an Editor: no plugins, themes or settings, and the API will refuse them.

Staging is `https://staging.fleurnicke.nl` and is a copy of live that is refreshed from live regularly, so staging may lose your work overnight. Live is `https://fleurnicke.nl`.

## Pages that exist

home (117), zwangerschap (118), familie (119), bruiloft (120), baby (121), contact (122). Check with `GET /wp/v2/pages?per_page=50&status=any` before assuming.

## Changing text

1. `GET /wp/v2/pages/<id>?context=edit` and take `content.raw`. It is block markup (`<!-- wp:paragraph -->`...). Change only the words; keep every block comment and tag. Never rewrite a whole page from scratch.
2. Save the new raw content to a file in the workspace and `POST /wp/v2/pages/<id>` on **staging** with `{"content": "..."}` built from it. WordPress keeps revisions, so the old version can be restored.
3. Read the page back from staging (`GET ...?context=view`) and check that the new text is there and nothing else moved.
4. Message Fleur (see the SOUL rule): what changed and the link `https://staging.fleurnicke.nl/<slug>/`. Run `wp.py live-request "<summary>"`; it sends her the approval code itself and prints a change id (keep it).
5. When Fleur sends the code, run `wp.py live-approve <id> <code>`. Then repeat the **same edit** on live within 15 minutes: fetch the live raw content again (it may differ from staging), apply the same text change, `POST` to live, read it back, send the live link. Append a line to `changes.md`. Live writes without an approval fail.

## Photos

Fleur sends photos on Telegram; Hermes stores the attachment as a file. `upload` it to staging first, add it to the page with a descriptive Dutch **alt text** (what is in the photo, no "afbeelding van"), show Fleur, and on approval upload the same file to live and place it there (media ids differ per environment). Do not resize or edit the photo, and never read its contents yourself (no vision tools, no base64): the file goes from disk to WordPress unseen. Use only the text description the gateway gives you for the alt text, or ask Fleur for one line. Ask which page and where when it is unclear.

## Alt texts and basics

- Every image needs an alt text. `GET /wp/v2/media?per_page=100` lists images; those with an empty `alt_text` are a monthly task (see `rhythm`), done on staging and approved like any change.
- Page titles and slugs: change only when Fleur asks, and never a slug on live without telling her that old links will break.

## Never

Delete content, change menus or the theme, touch the contact form, or install anything. For the contact form, plugin or technical wishes: pass them to Dave.
