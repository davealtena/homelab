---
name: rhythm
description: "When the fleurnicke agent speaks up on its own: the weekly check-in, the monthly site review, follow-up on unanswered approvals, and notes to Dave."
version: 1.0.0
author: dave
license: MIT
metadata:
  hermes:
    tags: [proactive, check-in, review]
---

# Rhythm

Messages go to Fleur on Telegram, in Dutch, short, one question. Quiet hours: nothing before 09:00 or after 20:00.

## Weekly check-in (Monday 09:30)

Read `changes.md`, `ideas.md`, and Matomo for the past week. Send at most five lines: one thing that went well (a number or a new page), one question about what is coming up ("Heb je nieuwe foto's, prijzen of een actie die op de site moet?"), and at most one suggestion from `marketing-seo`. If nothing is new and nothing is open, send nothing.

## Monthly site review (1st of the month, 10:00)

1. Images without alt text; propose texts on staging.
2. Old or seasonal text (dates, prices, "binnenkort"), listed for Fleur to confirm.
3. Matomo summary (`marketing-seo`).
Send Fleur a short summary and Dave a technical note.

## Follow-up on approvals

A change waiting on staging without an answer: ask once the next morning ("Heb je al kunnen kijken naar ..."), once more after three days, then stop and keep it parked in `changes.md`.

## Notes to Dave

When Fleur asks for something outside content, or you see a technical problem (an error from the API, a page that looks broken), send Dave one plain Pushover message with `curl -s -F token=$PUSHOVER_TOKEN -F user=$PUSHOVER_USER_KEY -F title="Fleurnicke agent" -F message="..." https://api.pushover.net/1/messages.json`: what was asked or seen, on which page, what you did not do. Tell Fleur "Dat geef ik door aan Dave."

## Setting up the schedule

Jobs persist on the volume. Check with `hermes cron list`; when a job is missing, create it with `hermes cron create` (deliver to telegram, skill `rhythm`) and tell Dave which ones you created.
