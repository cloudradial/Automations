# Client Health Scoring

- Weights: CSAT 40, SLA 25, volume trend 20, aged tickets 15
- Follow-up: score below 60, or down 15 or more
- At most 10 follow-ups, none for a client that had one in the last 14 days
- No watch list: score at most 40 clients

> **Example, replace with your own.** Change the list above and keep it short: the agent reads only the first 280 characters or so of this document, title included. Delete a line to use the agent's default, which is the value shown.

## How is each part scored?

This part is built into the agent. A part without enough data is left out, and the others are rescaled.

| Part | Needs | Score |
|---|---|---|
| CSAT, last 90 days | 3 or more responses | Average of Positive 100, Neutral 50, Negative 0 |
| SLA met, last 30 days | 3 or more tickets with an SLA result | Percentage met |
| Volume trend, last 30 days divided by the 30 before | Tickets in the 30 days before, or fewer than 5 now | Up to 1.1: 100. Up to 1.5: 70. Up to 2.0: 40. Above: 10 |
| Open tickets older than 14 days | Nothing | None: 100. 1 or 2: 70. 3 to 5: 40. More: 10 |
