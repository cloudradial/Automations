# See Every Client's Security Risks Across Your Whole Stack, Every Week

Once a week, this automation reads one client's security tools beyond Microsoft 365 (EDR, RMM and patching, email filtering, DNS filtering, SaaS monitoring and security awareness), checks that every computer in the RMM has an EDR agent, and ranks the risks it finds. It keeps one Planner card per risk in the client's CloudRadial portal, saves a monthly report in their Report Archive, and gives your team an internal note with the top risks.

## See it in action

**1. One AI agent reads the security tools, then a fixed step updates the cards, report and note.**

![The workflow in the AutomationAI designer: Prepare client, the Assess security tools agent, then Update cards, report and note](media/01-designer.png)

**2. The month's report is in the client's Report Archive.** It opens with the risk counts and a short summary, then lists each risk with its evidence and what to do.

![The Security posture 2026-12 report for a demo client: 5 risks, 2 of them high, a short summary, then a table with severity, risk, evidence and what to do](media/02-report.png)

**3. Each risk is a card on the client's Planner.**

![The client's Planner filtered to five cards that start with Security, such as Verify EDR coverage on both laptops and Replace unsupported .NET runtimes](media/03-planner-cards.png)

This was a live run for a demo client with two laptops and only Datto RMM connected.

## What happens

1. A Routine runs it for one client, once a week.
2. An AI agent finds the client in each of your security tools by name and reads them. It only reads; it changes nothing.
3. It compares the RMM's device list with the EDR agents, so a computer with no protection shows up as a risk.
4. It ranks up to 12 risks from Critical to Low, each with the evidence (counts, dates, up to five example devices) and what to do about it.
5. **Planner cards:** one card per risk, named "Security - " and the risk, for the 10 most severe. A card that already exists only gets its details refreshed, so the status and priority your team set are kept. Cards whose risk no longer shows up are listed in the note for someone to close.
6. **Report:** the month's report is saved in the client's Report Archive (Compliance > Reports, admins only) as "Security posture" and the month, refreshed each week.
7. **Internal note:** a summary with the top three risks goes on a PSA ticket you name. Or, if you ask for it, it opens a ticket only in weeks with a critical or high risk.

## What it protects

- **Read-only.** The agent may only call tools that list, get, search or count. It never scans, isolates, blocks, releases or resolves anything.
- **One client only.** If a tool has no single clear match for the client's name, that tool is skipped and reported as "client not found", never guessed.
- **No made-up numbers.** A tool it can't read is reported as not connected; its scores are left out.
- **Previews first.** Until the run input says `"confirm": true`, nothing is written; the run output shows the report, the cards it would create and the note.

## Works with

- **Ships with:** Huntress, SentinelOne, Guardz, Datto RMM, Action1, Mimecast, DNSFilter, SaaS Alerts and KnowBe4. Swap in the tools you use (see Technical details).
- **Microsoft 365:** pair it with [Keep a Client's Microsoft Secure Score Climbing](https://automations.cloudradial.com/marketplace/AAI-00097), which covers Secure Score, MFA and Conditional Access.
- **Portal:** CloudRadial Planner and Report Archive.
- **PSA:** the note can go to ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro or Zendesk.

## What you need

- AutomationAI, with CloudRadial API keys on the runner
- Your security tools' extensions installed and connected on the runner
- For the note: your PSA connected on the runner

## Set it up

1. **Download** the files from the [release](https://github.com/cloudradial/Automations/releases/tag/security-posture-review/v1.0.1).
2. Import `security-posture-agent.agent.yml` on **Agents > Custom > Import**.
3. If your tools differ from the nine above, edit the agent's extensions and the **Assess security tools** step's extensions to match (same list in both).
4. Import `security-posture-review.yml` on **Workflows > Import**, publish it and deploy it to your runner.
5. Run it once by hand for one client with `{"cloudradialCompanyId": 42}` and read the preview in the run output.
6. Create one **Routine** per client that runs it weekly with an input such as `{"cloudradialCompanyId": 42, "ticketId": "12345", "confirm": true}`.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/security-posture-review#technical-details) list the extensions and their tool counts, the run input and what was tested.

---

## Technical details

**Formerly:** Security Posture Agent 0.2.0 (agent only) | **Marketplace ID:** [AAI-00103](https://automations.cloudradial.com/marketplace/AAI-00103) | **Type:** Workflow plus agent | **Version:** 1.0.1 (agent 1.0.0)

## Files

Each version is published as a release, with this automation's `.yml` files attached. Download them from the [**release**](https://github.com/cloudradial/Automations/releases/tag/security-posture-review/v1.0.1).

| What | Link |
|---|---|
| View `security-posture-review.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/security-posture-review/security-posture-review.yml) |
| View `security-posture-agent.agent.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/security-posture-review/security-posture-agent.agent.yml) |
| Read tools of the default extensions | [`tools-snapshot.json`](https://github.com/cloudradial/Automations/blob/main/security-posture-review/tools-snapshot.json) |
| Download both files | [Release](https://github.com/cloudradial/Automations/releases/tag/security-posture-review/v1.0.1) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/security-posture-review) |

## How it works

| Step | Type | What it does |
|---|---|---|
| Prepare client | PowerShell (`_shared/cloudradial.ps1`) | Reads the client's name and its open "Security - " Planner cards, so the agent reuses their titles. Writes nothing. |
| Assess security tools | Agent `security-posture-agent` | Read tools only (names containing `_list_`, `_get_`, `_search_` or `_count_`). `autoApprove: false`, so any other tool call would wait for approval. |
| Update cards, report and note | PowerShell (`_shared/cloudradial.ps1`, `_shared/psa.ps1`) | With `confirm: true`: `Set-CrPlannerCard` for up to 10 risks (new cards get category Security and a priority from the severity; existing cards only get a new body, plus the right category number if 1.0.0 left the wrong one), `Add-CrArchiveReport` (archive "Security Posture", category Security, one report per month) and `Add-PsaNote -Marker "security-posture: company <id> <yyyy-Www>"` (once a week). |

## Why the tool list is short

A Pulsar or agent sends every tool of its extensions to the model, and OpenAI rejects more than 128 tools. The original Security Posture Agent (0.2.0) named 30 extensions, about 700 tools, three of which aren't in the catalog. This version keeps the CloudRadial writes in PowerShell, so all 128 tools go to your security stack. The default nine total 123.

| Extension | Tools | | Extension | Tools |
|---|---|---|---|---|
| huntress | 14 | | webroot | 16 |
| sentinelone | 15 | | cork | 14 |
| guardz | 8 | | knowbe4-user-events | 12 |
| datto-rmm | 21 | | unifi-site-manager | 9 |
| action1 | 11 | | domotz | 14 |
| mimecast | 18 | | n-central | 56 |
| dnsfilter | 11 | | scoutdns | 61 |
| saas-alerts | 11 | | ninjaone-rmm-readonly | 106 |
| knowbe4 | 14 | | | |

Counts are from the catalog on 2026-12-12. Keep your total under 128 if your runner uses OpenAI.

## Upgrading from 1.0.0

Import version 1.0.1 of the workflow, publish and deploy it, then point your Routines at it. The agent hasn't changed. It fixes two problems:

- **Weekly runs failed after the first one.** Once a client had a "Security - " card, the first step stopped with an error about the card's status. Any client with such a card was affected.
- **Cards had two categories.** The setup example used the number for Efficiency, so the Planner list said Security and the opened card said Efficiency. New cards are now always in Security, and existing cards are corrected the next time their risk is found. You can remove `plannerCategoryId` from your Routine input.

## Run input

| Field | Required | Default | Meaning |
|---|---|---|---|
| `cloudradialCompanyId` | Yes | | The client's CloudRadial company id. |
| `plannerCategoryId` | No | `6` (Security) | Only for a Planner category you added yourself: its number. CloudRadial's own categories are 1 to 7, and any of those is treated as Security. |
| `plannerCategory` | With `plannerCategoryId` | `Security` | The name of that category, so the Planner list and the card agree. |
| `confirm` | No | `false` | `true` writes the cards, the report and the note; otherwise preview only. |
| `ticketId` | No | | Put the weekly note on this PSA ticket. |
| `psaCompanyId` | No | | The client's PSA company id, for a new ticket. |
| `createTicket` | No | `false` | With `psaCompanyId`, open a ticket in weeks with a critical or high risk. |
| `companyName` | No | from CloudRadial | Name used to find the client in each tool. |

## Tested

- Mocked strict-mode test of both PowerShell steps: preview writes nothing; with confirm it creates new cards, only patches the body of an existing card, writes one archive item, lists a card whose risk disappeared, drops risks with no recommendation, and HTML-escapes tool data.
- Preview run in a test tenant on 2026-12-12: every step succeeded and nothing was written. Datto RMM was read (2 devices, 7 risks, 3 medium and 4 low); 7 tools had no credentials and KnowBe4 had no organization matching the client, all reported as such. The run never paused for approval, so no write tool was called.
- Live run with `confirm: true` on a demo client (2026-12-28), with only Datto RMM connected: created five Planner cards and the month's report in the Report Archive. It ran on a demo copy whose agent goal also renamed the client and its two laptops.
- Version 1.0.1 (2026-12-29), a live run on the same demo client with a made-up assessment in place of the agent: it updated the five existing cards, corrected their category number and created one new card. The report step was switched off for that run.
- Not yet tested: a client with an EDR connected (the coverage check), a second `confirm: true` run replacing the month's report, and the PSA note and ticket.
