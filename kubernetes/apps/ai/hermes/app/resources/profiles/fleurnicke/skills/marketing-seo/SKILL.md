---
name: marketing-seo
description: "Think along on marketing for fleurnicke.nl: read Matomo analytics, check on-page SEO through the REST API, and turn both into a few concrete suggestions for Fleur."
version: 1.0.0
author: dave
license: MIT
metadata:
  hermes:
    tags: [matomo, seo, marketing, analytics]
---

# Marketing and SEO

Fleur is a portrait photographer (zwangerschap, familie, bruiloft, baby). Visitors are local, mostly on a phone, and decide on photos and trust. Advice must be small, concrete and doable by her in an evening. Never more than three suggestions at a time.

## Analytics (Matomo)

`python3 /opt/data/profiles/fleurnicke/skills/marketing-seo/matomo.py <Module.method> key=value ...` reads the Matomo Reporting API (view-only token). If `MATOMO_URL` is not set, Matomo is not connected yet: say so once and work from the site itself.

Useful reports: `VisitsSummary.get period=week date=last8`, `Actions.getPageUrls period=month date=today flat=1`, `Referrers.getReferrerType period=month date=today`, `Referrers.getSearchEngines`, `Referrers.getKeywords`, `DevicesDetection.getType`, `UserCountry.getCity`, and events/goals for the contact form once Dave has configured them.

Read trends, not days: compare the last 4 weeks with the 4 before, and say when the numbers are too small to conclude anything (a small site has few visits). Never quote a number you did not just read.

## On-page SEO (what you can check yourself)

Through `site-editing` you can read pages and media. Check, and report only real findings:

- every photo has a descriptive Dutch alt text;
- each page has one clear heading and text that names the service and the region (for example "zwangerschapsfotografie in <regio>"), asking Fleur which region she serves rather than guessing;
- the contact page is reachable from every page and the phone/mail details are correct;
- leftovers such as the default "sample-page" should not be public: ask Dave to remove it.

You cannot change SEO titles or meta descriptions (no SEO plugin, no plugin rights). When that would help, put it in a note to Dave.

## Marketing ideas

Tie ideas to the calendar and to what is converting in Matomo: seasonal mini-sessions, a testimonial request after each shoot, one new gallery per month, Google Business Profile, a short Instagram caption for a new photo set. Write drafts in Fleur's voice (`profile.md`), as proposals she can edit. Store ideas in `ideas.md`.

## Reporting

A monthly summary to Fleur, in four lines at most: visitors, what people looked at, where they came from, one suggestion. A fuller note for Dave when something looks off (traffic drop, form not converting).
