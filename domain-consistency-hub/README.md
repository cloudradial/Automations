# Keep a Client's Domains the Same in Your PSA, CloudRadial and IT Glue or Hudu

Once a month, this automation reads one client's domains from your PSA, which it treats as the source of truth, and checks them against the client's domains in CloudRadial and in your documentation tool. It adds the domains CloudRadial is missing, fills in blank registrar, hosting and expiry details, adds the domains Hudu or IT Glue is missing, and puts anything that needs a person on one Planner card and in an internal note.

## See it in action

**1. AutomationAI compares the domains, whichever PSA you use.**

![The workflow in the AutomationAI designer: Prepare client, a check for Autotask or ConnectWise, then a Read domains agent and an Update CloudRadial, card and note step for each PSA](media/01-designer.png)

**2. Anything that needs a person is on the client's Planner board.**

![The Domain consistency review card: meridian-events.example expires 2027-07-15 in CloudRadial but 2027-08-15 in the PSA](media/02-planner-card.png)

This was a live run on an Autotask sandbox with a demo client and no documentation tool. It also filled in the hosting company on four CloudRadial domains. The card picture was retaken on version 1.0.2, with the same finding.

## What happens

1. A Routine runs it for one client, once a month.
2. It works out your PSA from the runner (Autotask, ConnectWise PSA or HaloPSA) and runs the matching AI agent.
3. The agent finds the client in the PSA by name and reads its configuration items of your domain type (for example "Domain" or "Website"). It only reads the PSA; it never changes it.
4. It reads the client's domains in your documentation tool: Hudu Websites, or IT Glue's Domains and a domain flexible asset type you name.
5. **CloudRadial:** domains in the PSA but not in CloudRadial are added (up to 25 a run). For domains in both, blank registrar, hosting company, expiry and contact fields are filled in from the PSA. A value that differs is listed for review, and only replaced if you turn that on. Nothing is ever deleted.
6. **Documentation tool:** domains it's missing are added as Hudu websites or IT Glue flexible assets. Existing entries are never changed or deleted. Each add waits for approval.
7. **Planner card and note:** anything left over (values that differ, domains only in CloudRadial, gaps in the documentation tool, possible aliases or parked domains) goes on one Planner card, "Domain consistency review", and in an internal note summary on a PSA ticket you name.

## What it protects

- **The PSA is never written.** The agent only reads it.
- **One client only.** If the client has no single clear match in the PSA or the documentation tool, that system is reported as "client not found", and nothing is written to CloudRadial.
- **No overwrites by default.** CloudRadial values that differ from the PSA stay as they are until you set `overwriteDifferences`.
- **Approval for documentation writes.** Every Hudu or IT Glue add waits for someone to approve it.
- **Previews first.** Until the run input says `"confirm": true`, nothing is written; the run output shows what would change.

## Works with

- **PSA (source of truth):** Autotask, ConnectWise PSA or HaloPSA.
- **Documentation tool:** Hudu or IT Glue, or none.
- **Portal:** CloudRadial domains and Planner.
- **Pairs with:** [Never Let a Client Domain Expire](https://automations.cloudradial.com/marketplace/AAI-00023), which reads the expiry dates this one fills in.

## What you need

- AutomationAI, with CloudRadial API keys on the runner
- Your PSA connected on the runner (the `PSA-Type` secret set to autotask, connectwise or halopsa), and its extension installed: autotask-psa, connectwise-manage or halo-psa-readonly
- The hudu or it-glue extension installed and connected, if you use one
- Domains kept in the PSA as configuration items (or assets in HaloPSA) of one type

## Set it up

1. **Download** the files from the [release](https://github.com/cloudradial/Automations/releases/tag/domain-consistency-hub/v1.0.2).
2. Import the agent for your PSA: on **Agents > Custom**, choose **AI Generate**, then **Author manually or import a .yml**, and upload `domain-consistency-autotask.agent.yml`, `domain-consistency-connectwise.agent.yml` or `domain-consistency-halo.agent.yml`.
3. Import `domain-consistency-hub.yml` on **Workflows > Import**, publish it and deploy it to your runner.
4. Run it once by hand for one client with `{"cloudradialCompanyId": 42, "docTool": "hudu"}` and read the preview in the run output.
5. Create one **Routine** per client that runs it monthly with an input such as `{"cloudradialCompanyId": 42, "docTool": "hudu", "ticketId": "12345", "confirm": true}`.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/domain-consistency-hub#technical-details) cover the agents, the run input and what was tested.

---

## Technical details

**Formerly:** Domain Consistency Hub (CloudRadial in the Middle) 1.0.0 (agent only) | **Marketplace ID:** [AAI-00104](https://automations.cloudradial.com/marketplace/AAI-00104) | **Type:** Workflow plus agent | **Version:** 1.0.2 (agents 1.0.1)

## Files

Each version is published as a release, with this automation's `.yml` files attached. Download them from the [**release**](https://github.com/cloudradial/Automations/releases/tag/domain-consistency-hub/v1.0.2).

| What | Link |
|---|---|
| View `domain-consistency-hub.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/domain-consistency-hub/domain-consistency-hub.yml) |
| View the Autotask agent | [GitHub](https://github.com/cloudradial/Automations/blob/main/domain-consistency-hub/domain-consistency-autotask.agent.yml) |
| View the ConnectWise agent | [GitHub](https://github.com/cloudradial/Automations/blob/main/domain-consistency-hub/domain-consistency-connectwise.agent.yml) |
| View the HaloPSA agent | [GitHub](https://github.com/cloudradial/Automations/blob/main/domain-consistency-hub/domain-consistency-halo.agent.yml) |
| Download all files | [Release](https://github.com/cloudradial/Automations/releases/tag/domain-consistency-hub/v1.0.2) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/domain-consistency-hub) |

## How it works

| Step | Type | What it does |
|---|---|---|
| Prepare client | PowerShell (`_shared/cloudradial.ps1`, `_shared/psa.ps1`) | Reads the client's name and CloudRadial domains (`/v2/odata/domain`) and the PSA with `Get-PsaType` (run input `psa`, then the `PSA-Type` secret). Stops with a message for a PSA other than Autotask, ConnectWise or HaloPSA. Writes nothing. |
| Autotask? / ConnectWise? | Condition | Picks the branch for the PSA; HaloPSA is the last branch. |
| Read domains (one per PSA) | Agent `domain-consistency-autotask`, `-connectwise` or `-halo` | Reads the PSA (read-only) and the documentation tool. With `confirm: true` it calls `hudu_create_website` or `itglue_create_flexible_asset` for missing domains, at most 20 a run. `autoApprove: false`, so each write waits for approval. |
| Update CloudRadial, card and note (one per PSA) | PowerShell (`_shared/cloudradial.ps1`, `_shared/psa.ps1`) | With `confirm: true`: `POST /v2/domain` for missing domains (up to 25), `PATCH /v2/domain/{companyDomainId}` to fill blank fields, `Set-CrPlannerCard` for "Domain consistency review" (category Compliance unless you choose another) and `Add-PsaNote -Marker "domain-consistency: company <id> <yyyy-MM>"` (once a month). |

## Why three agents

An agent sends every tool of its extensions to the model, and OpenAI rejects more than 128 tools. One agent with Autotask, ConnectWise, IT Glue and Hudu would send 158, so each PSA gets its own agent: Autotask 88 tools (autotask-psa 33, it-glue 37, hudu 18), ConnectWise 125 (connectwise-manage 70) and HaloPSA 110 (halo-psa-readonly 55). The CloudRadial writes stay in PowerShell, so no CloudRadial extension is needed.

The workflow engine can't pass the output of a step that didn't run, so each branch has its own copy of the report step. The copies are generated from one script and are identical.

Counts are from the catalog on 2026-12-12.

## Run input

| Field | Required | Default | Meaning |
|---|---|---|---|
| `cloudradialCompanyId` | Yes | | The client's CloudRadial company id. |
| `docTool` | No | `hudu` | `hudu`, `itglue` or `none`. |
| `domainConfigType` | No | `Domain` | The PSA configuration type (HaloPSA asset type) that holds domains. |
| `itGlueAssetType` | No | | The IT Glue flexible asset type for domains. Without it, IT Glue gaps are only reported. |
| `plannerCategoryId` | No | `4` (Compliance) | The card's Planner category: 1 Decision Making, 2 Collaboration, 3 Productivity, 4 Compliance, 5 Continuity, 6 Security, 7 Efficiency, or the number of one you added. |
| `plannerCategory` | For a category you added | `Documentation` | That category's name, so the Planner list and the card agree. Not used with 1 to 7. |
| `confirm` | No | `false` | `true` writes CloudRadial, the documentation tool, the card and the note; otherwise preview only. |
| `createMissingDomains` | No | `true` | Add PSA domains that CloudRadial is missing. |
| `overwriteDifferences` | No | `false` | Replace CloudRadial values that differ from the PSA. |
| `ticketId` | No | | Put the monthly note on this PSA ticket. |
| `psaCompanyId` | No | | The client's PSA company id, for a new ticket. |
| `createTicket` | No | `false` | With `psaCompanyId`, open a ticket in months where something needs review. |
| `psa` | No | the `PSA-Type` secret | Override the PSA: `autotask`, `connectwise` or `halopsa`. |
| `companyName` | No | from CloudRadial | Name used to find the client in the PSA and the documentation tool. |

Registrar, hosting company, contact name and phone are compared without case, spaces or punctuation, so "Example Inc." and "Example Inc" match. Domain names are compared in lowercase without `http(s)://`, `www.`, a path or a trailing dot. IP addresses and `*.onmicrosoft.com` tenant names are skipped.

## Tested

- Mocked strict-mode test of the PowerShell steps: preview writes nothing; with confirm it adds a missing domain, fills blank fields with two PATCH calls, lists a differing value without overwriting it, lists a domain only in CloudRadial, creates the Planner card, writes nothing to CloudRadial when the PSA client isn't found, stops when the agent returns nothing, and stops for an unsupported or missing PSA.
- Preview run in a test tenant on 2026-12-14 (ConnectWise runner, IT Glue): every step succeeded and nothing was written. The ConnectWise branch ran; the agent matched the client in ConnectWise, found no Domain configuration type, and reported IT Glue as not connected (no IT Glue secret on the runner). The run never paused for approval.
- Mocked test of the 1.0.1 report step for all three PSAs, 63 checks: blank fields are filled in with a JSON Patch list, real differences are still listed and only replaced with `overwriteDifferences`, the note goes only to the PSA in the run input, and an existing card is updated in every Planner status.
- Live runs on an Autotask sandbox on 2026-12-22, with a demo client, five domain configuration items, `docTool: none` and `psa: autotask`:
  - **1.0.0:** the missing domain was added and the Planner card created, but all four updates to existing domains failed, and one of three runs stopped at the agent's 25-turn limit and wrote nothing.
  - **1.0.1:** the hosting company was filled in on all four domains and read back in CloudRadial, the different expiry date was listed and left alone, the existing Planner card was updated, and the internal note was written on the Autotask ticket. A repeat run on the released files changed no domains, kept the one real difference on the card and didn't post the note again. The agent finished within its turn limit in all five 1.0.1 runs.
- Version 1.0.2 (2026-12-29): 23 mocked checks of the Planner card on all three PSA branches, and a live run on the demo client with a made-up agent result. It corrected the existing card's category and changed no domains. Creating a new card in Compliance was only tested with mocks.
- Not yet tested: the HaloPSA branch, a connected Hudu or IT Glue, `overwriteDifferences` on a live portal, `createTicket`, and the PSA ticket note on ConnectWise or HaloPSA.

## Fixed in 1.0.2

- **The card has one category.** Earlier versions named the card's category Documentation, which isn't one of CloudRadial's own, and the setup example used the number for Efficiency. The Planner list showed one and the opened card the other. New cards now go in Compliance, or the category whose number you send.
- **Existing cards are corrected** on the next run, unless your portal has its own Documentation category or someone moved the card.
- **No category number is needed.** Without one, 1.0.1 only previewed a new card.

To upgrade, import the workflow again, publish and deploy it, and point your Routines at it. The agents haven't changed. If your Routine input has `"plannerCategoryId": 7` from the old example, remove it to use Compliance.

## Fixed in 1.0.1

- **Existing CloudRadial domains can be updated.** 1.0.0 sent the changes in a form CloudRadial refuses (HTTP 400), so blanks were never filled in and `overwriteDifferences` had no effect.
- **The note goes to the PSA in the run input.** 1.0.0 used only the `PSA-Type` secret, so without that secret an Autotask or HaloPSA note was sent to ConnectWise.
- **A second run no longer stops at the Planner card.** 1.0.0 couldn't read the card's status once the card existed, so every later run failed at the last step.
- **The card's summary keeps up.** It now shows the current number of items instead of the number from the first run.
- **Fewer false alarms.** Punctuation alone no longer counts as a difference, and the agents are told not to list a domain as ambiguous only because CloudRadial or the documentation tool is missing it.
- **The agents are told to finish within their 25-turn limit.** 1.0.0 asked for up to 40 tool calls.

If your CloudRadial keys are saved under a company in AutomationAI instead of on the runner, set **Company** on the "Prepare client" and "Update CloudRadial, card and note" steps.
