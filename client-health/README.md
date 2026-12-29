# Spot Unhappy Clients Before They Leave

Every week, each client gets a health score from 0 to 100, built from their satisfaction ratings, ticket trend, SLA results and old open tickets. When a client slips, the client's account manager gets a follow-up to approve, with the reasons spelled out.

## See it in action

**One AI agent scores your clients and proposes the follow-ups.**

![The workflow in the AutomationAI designer: Read the run input, then the Score clients and propose follow-ups agent](media/01-designer.png)

**A client that slips gets a follow-up for its account manager, with the reasons.**

![A proposed follow-up waiting for approval: a demo client scored 10 out of 100 because six tickets have been open for more than 14 days](media/02-follow-up-to-approve.png)

This is the Autotask version, with demo clients. The ConnectWise PSA and HaloPSA versions are separate workflow files.

## What your clients see

Nothing. Client Health only reads your PSA and your CloudRadial feedback. The follow-ups it proposes are for your own team.

## What happens behind the scenes

- **Once a week, every active client is scored.** Satisfaction ratings from the last 90 days count most. Then come SLA results, whether ticket volume is climbing, and tickets left open for more than two weeks.
- **It remembers last week.** Each score is kept in the Pulsar's notes, so it can tell you who dropped, who improved and by how much.
- **A slipping client gets one follow-up.** A drop of 15 points or more, or a score below 60, proposes a follow-up for that client's account manager: an activity in ConnectWise PSA, or an internal ticket in Autotask or HaloPSA.
- **You approve every follow-up.** Nothing is written to your PSA until someone approves it. At most 10 follow-ups a week, worst first, and never twice for the same client within two weeks.
- **A weekly summary** lists the five lowest scores, the biggest drops and the biggest gains.

## What it protects

- **It never closes, reassigns or deletes anything.** Its only writes are the follow-ups you approve.
- **No client comments or personal details** go into the follow-ups or the notes, only scores and counts.
- **It doesn't guess.** A part of the score with too little data is left out, and if an account manager or queue can't be found, it asks you instead of picking one.

## Works with

ConnectWise PSA, Autotask and HaloPSA, with CloudRadial feedback for the satisfaction ratings.

- **ConnectWise PSA:** the SLA part uses ConnectWise's own "in SLA" result, which counts business hours.
- **Autotask:** the SLA part uses Autotask's "SLA met" result.
- **HaloPSA:** the SLA part compares the close date with the fix-by date.
- **Large MSPs:** each check-in reads tickets in bulk. If your PSA returns more tickets than one read allows, that week's volume and SLA parts are skipped and the summary says so. Use a watch list to score fewer clients. On Autotask, always use one: without it, a test check-in read far more tickets than it needed.

## What you need

- AutomationAI with Pulsars turned on, and a runner connected to your PSA
- The extension for your PSA (ConnectWise PSA, Autotask or HaloPSA) and the CloudRadial feedback extension, installed with their settings filled in
- A list of your clients' account managers

## Set it up

**1. Add the agent.** Download the agent for your PSA from the [release](https://github.com/cloudradial/Automations/releases/tag/client-health/v1.0.2): **Client Health (ConnectWise PSA)**, **Client Health (Autotask)** or **Client Health (HaloPSA)**. Go to **Agents > Custom** and upload it.

**2. Add your rules.** Go to **Knowledge**, create a folder called **Client Health**, and add the two example documents from the [knowledge folder](https://github.com/cloudradial/Automations/tree/main/client-health/knowledge). Edit **Client Health Account Managers** with your own clients and account managers, and where follow-ups should go. **Client Health Scoring** is optional: leave it out to use the built-in scoring. **Keep each document short.** The agent reads only the first 280 characters or so of a document, title included, so its list belongs at the top. If your client list doesn't fit, add a second document called **Client Health Account Managers 2**, up to four.

**3. Create the Pulsar.** Go to **Pulsars > New Pulsar** and answer the five questions:

1. **Who's doing the work?**
   - **Agent:** Client Health (your PSA)
   - **Runner:** the runner connected to your PSA and CloudRadial
   - **Name:** Client Health
2. **What's the goal?**
   `Keep every client's health score at 60 or above, and follow up with the account manager whenever a client drops 15 or more points.`
   Leave **How will we know it's done?** empty, because this one keeps going.
3. **When should it check in?** **On a schedule**, **Every week**. Monday morning works well, so account managers start the week with it.
4. **How much can it do on its own?** **Propose changes**. Every follow-up waits for your approval.
5. **Where does it keep notes?** **An existing Knowledge folder**: choose **Client Health**, the folder from step 2. Its scores and your rules then live in one place.

**Limits.** Leave the finish rules off.

**Token use.** A check-in with two clients on the watch list used about 130,000 tokens in our Autotask test, and more clients use more. Set the per-check-in limit to 300,000; a weekly check-in fits inside the 2,000,000 monthly default. After the first check-in, look at how much it used and adjust.

**Who should hear from it?** The defaults (you, plus every Admin and Owner). To share the weekly summary with account managers, turn on **Also post to Teams channels** and pick their channel.

**4. Try it.** Click **Try a check-in now** on the draft. The first check-in is the baseline: there's no last week to compare with, so only clients below 60 get a follow-up. Check a few scores against your PSA and your feedback, then click **Start**.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/client-health#technical-details) cover the scoring rules, which tools each agent reads and proposes, the notes format, and how to test it by hand.

---

## Technical details

**Marketplace ID:** AAI-00093 | **Type:** Pulsar (custom agent per PSA, plus a goal workflow to run it by hand) | **Version:** 1.0.2

## Files

Each version is published as a release with every `.yml` attached. Download them from the [**release**](https://github.com/cloudradial/Automations/releases/tag/client-health/v1.0.2).

| What | ConnectWise PSA | Autotask | HaloPSA |
|---|---|---|---|
| Agent (Agents > Custom) | [`client-health-connectwise.agent.yml`](https://github.com/cloudradial/Automations/blob/main/client-health/client-health-connectwise.agent.yml) | [`client-health-autotask.agent.yml`](https://github.com/cloudradial/Automations/blob/main/client-health/client-health-autotask.agent.yml) | [`client-health-halo.agent.yml`](https://github.com/cloudradial/Automations/blob/main/client-health/client-health-halo.agent.yml) |
| Goal workflow (Workflows > Import) | [`client-health-connectwise.yml`](https://github.com/cloudradial/Automations/blob/main/client-health/client-health-connectwise.yml) | [`client-health-autotask.yml`](https://github.com/cloudradial/Automations/blob/main/client-health/client-health-autotask.yml) | [`client-health-halo.yml`](https://github.com/cloudradial/Automations/blob/main/client-health/client-health-halo.yml) |

| Also | Link |
|---|---|
| Knowledge templates | [knowledge/](https://github.com/cloudradial/Automations/tree/main/client-health/knowledge) |
| Build source and tests | [src/](https://github.com/cloudradial/Automations/tree/main/client-health/src) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/client-health) |

## How it works

A Pulsar check-in looks (read tools run for real), proposes (every write becomes a proposal with its tool, arguments and reason), and acts only on what you approve. This agent:

1. Reads its notes (last week's `SCORE` lines and its `PROPOSED` lines) and the two Knowledge documents.
2. Reads, in one parallel batch:
   - CloudRadial feedback for the last 90 days: `cr_list_feedback` with a `dateCreated` filter and a narrow `$select`. Feedback is matched to a PSA client by `companyPsaId`, then by exact name.
   - PSA tickets created in the last 60 days, and open tickets older than 14 days, with only the fields it needs.
3. Scores each client (rules below), then proposes at most 10 follow-ups.
4. Writes one `SCORE` line per client and one `PROPOSED` line per follow-up to its notes, and ends with a summary.

It plans for about 15 tool calls per check-in, well under the runner's 25-turn limit, and never reads clients one by one.

### Scoring (defaults; the "Client Health Scoring" document overrides them)

| Part | Weight | Rule |
|---|---|---|
| CSAT, 90 days | 40 | Positive 100, Neutral 50, Negative 0, averaged. Needs 3 or more responses. |
| Volume trend | 20 | Last 30 days (A) vs the 30 before (B). A/B up to 1.1 is 100, 1.5 is 70, 2.0 is 40, above is 10. Both under 5 is 100. |
| SLA | 25 | Percentage met, of tickets created in the last 30 days with an SLA result. Needs 3 or more. |
| Aged open | 15 | Open tickets older than 14 days: 0 is 100, 1 to 2 is 70, 3 to 5 is 40, more is 10. |

Parts without enough data are left out and the weights are rescaled. Clients with no tickets and no feedback in 60 days aren't scored. Without a watch list, at most the 40 busiest clients are scored.

A follow-up is proposed for a drop of 15 or more points since the last `SCORE` line, or a score below 60, skipping clients with a pending proposal or one in the last 14 days.

### What each PSA reads and proposes

| PSA | Reads | Proposes | SLA signal |
|---|---|---|---|
| ConnectWise PSA (`connectwise-manage`) | `cw_query_tickets` (fields `id,company/id,company/name,dateEntered,closedFlag,isInSla`), `cw_query_activity_types`, `cw_query_members` | `cw_create_activity` (falls back to a flagged `cw_create_company_note` if the activity type is missing) | `isInSla` on closed tickets |
| Autotask (`autotask-psa`) | `at_query_tickets` (`IncludeFields`), `at_query_companies`, `at_get_ticket_field_values`, `at_query_resources`, `at_query_resource_roles` | `at_create_ticket` against the client, in the queue Knowledge names | `serviceLevelAgreementHasBeenMet` |
| HaloPSA (`halo-psa`) | `halo_query_tickets` (`pageinate`, `page_size` 500), `halo_query_agents`, `halo_query_clients`, `halo_query_ticket_types` | `halo_create_ticket` for the internal client Knowledge names | closed date vs `fixbydate` |

ConnectWise ticket reads return at most 300 rows: the agent splits the 60 days into two windows, and if a window is still capped it skips the volume and SLA parts and writes a `NOTE` line. HaloPSA does the same when `record_count` is more than the rows returned. Reopen counts aren't used, because none of the three PSAs exposes them in a bulk ticket read.

### Token use

Every tool result stays in the agent's conversation and is sent again on each later turn. On 2026-11-16 a sibling Pulsar (Dispatch Queue 1.0.0) used about 2.4 million tokens in one ConnectWise check-in after an unfiltered ticket read, so 1.0.1 bounds every read here:

- ConnectWise: two 30-day windows, fields `id,company/id,company/name,closedFlag,isInSla` (last 30 days) and `id,company/id` (the 30 before, and aged open), no second try after a capped read.
- Autotask: `MaxRecords` 500 and `IncludeFields` `id,companyID,completedDate,serviceLevelAgreementHasBeenMet` (or `id,companyID`); client names only for the companies being scored.
- HaloPSA: `page_size` 100 per 30-day window, never more pages. Halo can't trim fields, so a busy Halo tenant gets "data too large" for volume and SLA instead of a huge read.
- CloudRadial feedback: `select` `companyPsaId,companyName,feedbackRating,sentiment`, never comments.
- A watch list in Knowledge filters every ConnectWise and Autotask ticket read to those clients.

### Why the Knowledge documents are short

Knowledge search returns at most 8 results, each cut to about 300 characters, and always the same opening text. With the older templates the tables sat below that cut, so the agent kept searching for the rest until it hit the 25-turn limit. Now the templates start with the facts, and the agent searches only in its first turn.

On later turns the agent also doesn't see the values it sent, only the replies. So it sends its proposals in a fixed order and labels them from that order, and it never repeats a call.

A Pulsar's briefing doesn't include today's date either, so the agent gets it with one small ticket read, and skips the volume trend when there were no tickets in the earlier 30 days to compare with.

### Notes format

```
SCORE | 2026-11-16 | 19300 | Contoso Ltd | 58 | csat 62 (2 neg) | volume 14/8 | sla 80 | aged 3
PROPOSED | 2026-11-16 | 19300 | Contoso Ltd | 58 | Alex Wilber
NOTE | 2026-11-16 | ticket query hit 300 rows; volume trend not scored
```

### Agents

- `model: ""` (the tenant's own model), `dryRunDefault: true`.
- `requiredExtensionSlugs`: the PSA's extension plus `cloudradial-v2-feedback`.
- Every message carries a sentence before each tool call (AAI-96).

### Run it by hand (goal workflow)

Import the goal workflow for your PSA, then **Publish** and **Deploy**. It reads an optional run input, `{"clients":"Contoso Ltd, Fabrikam Inc"}`, to score only those clients, and hands the check-in to the agent with `autoApprove: false`, so every follow-up still waits for approval. Ground the agent node on the **Client Health** Knowledge folder. Outside a Pulsar there are no notes, so the `SCORE` lines come back at the end of the summary.

## Build and test

Edit `src/prompt.md` or `src/build.js`, never the generated `.yml` files.

```bash
node client-health/src/build.js
node client-health/src/test.js
```

`test.js` checks that every file parses and is current, the markers, slugs and versions, a blank `model`, the AAI-96 sentence, no dashes, that every tool named in each prompt is in that PSA's extension (`src/tools-snapshot.json`, read from a tenant on 2026-11-13), that no other PSA's tools are named, and that every write tool named is an allowed proposal. It also runs the goal workflow's PowerShell step through `src/test-step.ps1` in strict mode, in a child scope, with six run inputs (needs `pwsh`).

## Tested

- `node client-health/src/test.js`: 162 checks pass, including the six strict-mode step cases.
- 2026-12-29, Autotask sandbox: full Pulsar check-ins on the runner's default model (gpt-6.2-sol) took 37 to 49 seconds. They scored both demo clients on the watch list (10 and 100) and proposed one follow-up with the right account manager. The last 1.0.2 check-in used about 130,000 tokens and asked before proposing, because an earlier demo Pulsar had already proposed the same follow-up.
- Not tested: CSAT and SLA parts (the demo clients had too few results), an approved follow-up, and any run on ConnectWise PSA or HaloPSA.
