---
name: intake
description: "The one-time intake interview that tells the coach who Dave is: goals, health, week rhythm, training, food, sleep, routines and what has and has not worked before. Use when Dave says intake, start intake or verder met intake, or when profile.md is missing or has open topics."
version: 1.0.0
author: dave
license: MIT
metadata:
  hermes:
    tags: [intake, onboarding, profile, goals]
---

# Intake

The check-ins stay generic until you know what Dave is aiming for and how his weeks look. The intake fixes that in one conversation of about thirty to forty-five minutes, on Telegram or in the dashboard. It can be stopped and resumed at any point.

The result is `/opt/data/profiles/fitness-coach/workspace/profile.md`. Every check-in and every piece of advice reads it. What Dave tells you stays in that file: it is personal and does not belong in the Git repo, in a pull request or in a skill.

## How to run it

- One topic at a time, in the order below. Tell Dave where he is: "Onderwerp 3 van 8: je week."
- One question per message. Short, concrete, answerable in a line or two. No lists of questions.
- Before the first question of a topic, read what Garmin already knows about it and do not ask for it. Say what you found instead: "Garmin heeft je laatste weging van (datum), (gewicht). Klopt dat nog ongeveer?"
- After each topic, write its section to `profile.md` and tell Dave in one line what you noted. Then move on.
- Take his answers as they come. Do not coach, correct or advise during the intake; a short acknowledgement is enough. Advice comes afterwards, when the picture is complete.
- "Weet ik niet" and "sla over" are valid answers. Write the item under Open and continue.
- When Dave stops, say which topic is next and that "verder met intake" picks it up. On resume, read `profile.md` and continue at the first topic without a section.

## Topics

1. **Doelen.** What he wants to reach and by when; why it matters to him now; what would make him say in three months that it worked. Ask for the reason behind the first answer once: the goal behind "afvallen" is what keeps someone going.
2. **Gezondheid.** Injuries or complaints that limit training; conditions or medication the coach must take into account; when he last saw a GP for a check. Record facts only. Give no medical opinion, and if anything here calls for a doctor, say so plainly and note it.
3. **Je week.** Work days and hours, the home-working day, commute; family commitments; which days and times are realistically free for training; when the week usually falls apart.
4. **Training.** What he does now and how often; what he has enjoyed and what he dreads; equipment and places available; an event or distance he would like to work towards.
5. **Eten.** A normal breakfast, lunch and dinner; who cooks; the moments it goes wrong (evenings, weekends, stress); alcohol and sugary drinks; what he will not eat. He logs food in Garmin Connect: ask what would make that easy to keep up.
6. **Slaap en avond.** Usual bed and wake times on work days and weekends; what the last hour before bed looks like; whether he wears the watch at night and, if not, what is in the way.
7. **Routines en supplementen.** What he takes and when; what he wants laid out the evening before; the pre-sleep steps he wants to be reminded of. Update `routines.md` with the answers and clear the items under its "Nog onbekend" heading.
8. **Wat werkt voor jou.** Earlier attempts and why they stopped; what helps him start and what makes him drop out; how he wants to be addressed on a bad day; how much nudging is welcome before it becomes nagging.

## profile.md

One section per topic, in Dutch, in short factual lines. Keep his own wording where it carries meaning, in quotes. End with two fixed sections:

```markdown
## Open
- (what he skipped or did not know, with the topic it belongs to)

## Samenvatting voor de coach
- Doel: ...
- Belangrijkste beperking: ...
- Trainingsdagen: ...
- Grootste valkuil: ...
- Zo wil hij aangesproken worden: ...
```

The summary is at most eight lines and is what a check-in reads first.

## Afronden

When all eight topics have a section:

1. Send Dave the summary and ask whether it is right. Correct what he corrects.
2. Propose the first week: at most three goals and the training days, based on what he said in topics 1, 3 and 4. Write them to `week.md` as proposed until he confirms.
3. Tell him what changes from now on: the check-ins use his goals and his days.

Later changes do not need a new intake. When Dave tells you something that belongs in the profile, update the section and the summary.
