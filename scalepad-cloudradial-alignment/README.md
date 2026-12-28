# Review Messy ScalePad Data Before You Migrate

Moving clients from ScalePad Lifecycle Manager to CloudRadial, and the data is messy? An AI agent matches your clients, reads both sides, and gives you a reviewed plan to approve before the move runs.

## See it in action

**One AI agent reads both sides and drafts the plan for you to approve.**

![The workflow in the AutomationAI designer: Run inputs, then the Alignment Agent](media/01-designer.png)

## What happens

This is optional. The move itself is done by the [ScalePad to CloudRadial Sync](https://github.com/cloudradial/Automations/tree/main/scalepad-cloudradial-sync). Use this first when client matches are unclear, devices are typed wrong, or warranty dates conflict.

Your team runs it in AutomationAI for one client, or lets it plan for up to three matched clients at once. The agent:

- Matches each ScalePad client to its CloudRadial company.
- Reads both sides and works out where each item belongs: computers and servers, other hardware, installed software, assessments, roadmap and budget, and deliverable PDFs.
- Hands you a plan: what the Sync will move, the exact settings to run the Sync with, what it will skip, and what needs a person to look at.
- Makes up to 10 small corrections itself, once you approve them.

Other hardware, like network gear, mobile devices and printers, ends up as flexible assets grouped by kind of device. Your clients don't see any of this; it all happens on your side.

**Keep warranty dates in step.** After the move, run it on a schedule with the warranty phase. It copies ScalePad's warranty end dates onto your clients' computers and servers in CloudRadial, so warranty reports stay right.

## What it protects

- **Preview by default.** The agent reads everything and shows each change it would make, but changes nothing until you switch it live.
- **You approve every change.** Each write waits for you in the **Inbox**.
- **Nothing changes without a named client.** A run across all clients only plans.
- **Small fixes only.** At most 10 direct corrections. Bulk moves always go through the Sync, which has its own preview.
- **Clients land on the right record.** You're warned to check a client doesn't match your own MSP's company.
- **Warranty runs only fill or fix dates.** They never clear a date, never add devices, and stop after a set number of changes each run.

## Works with

- **ScalePad Lifecycle Manager:** the source. Your ScalePad extension must be up to date; older versions read only the first page of each list, so counts come out low.
- **CloudRadial:** the destination, through the CloudRadial extensions in AutomationAI.
- **ScalePad to CloudRadial Sync:** required. It does the actual move.
- **IT Glue:** not used.

## What you need

- AutomationAI, with the ScalePad (Lifecycle Manager) and CloudRadial extensions installed
- The ScalePad to CloudRadial Sync workflow
- The migration map file that comes with this automation, uploaded to Knowledge

## Set it up

1. **Download** the [files](https://github.com/cloudradial/Automations/releases/tag/scalepad-cloudradial-alignment/v1.1.0): the agent, the workflow and the migration map.
2. Go to **Agents > Custom > Import** and upload the agent first. The workflow can't find it otherwise.
3. Upload the migration map to a **Knowledge** folder.
4. Go to **Workflows > Import**, upload the workflow, then click **Publish** and **Deploy**.
5. Open the workflow's agent step, turn on **Ground on knowledge**, and attach the map. Use **Preview recall** to check it comes back. Every install needs this step.
6. Run it as a plan for one client and review the plan. Then run it again to apply, and approve each change in the **Inbox**.

**Going live.** The agent's own corrections stay in preview until you change one setting in the agent file and import it again. The [technical details](https://github.com/cloudradial/Automations/tree/main/scalepad-cloudradial-alignment#dry-run-and-going-live) walk you through it.

**Test it.** Run a plan for one client and check it matched the right CloudRadial company.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/scalepad-cloudradial-alignment#technical-details) cover every run setting, what it hands to the Sync, and what to confirm in your tenant.

---

## Technical details

**Formerly:** ScalePad → CloudRadial Alignment | **Marketplace ID:** AAI-00033 | **Type:** Agent + Workflow | **Version:** 1.1.0

## Files

Each version is published as a release, with this automation's `.yml` file(s) attached. Download it from the [**release**](https://github.com/cloudradial/Automations/releases/tag/scalepad-cloudradial-alignment/v1.1.0).

**Import in this order.** A workflow can't find its agent until the agent is imported.

1. Import the **ScalePad to CloudRadial Alignment** agent, [`scalepad-cloudradial-alignment.agent.yml`](https://github.com/cloudradial/Automations/blob/main/scalepad-cloudradial-alignment/scalepad-cloudradial-alignment.agent.yml), on **Agents → Custom → Import**.
2. Import [`scalepad-cloudradial-alignment.yml`](https://github.com/cloudradial/Automations/blob/main/scalepad-cloudradial-alignment/scalepad-cloudradial-alignment.yml) on **Workflows → Import**.

| What | Link |
|---|---|
| View `scalepad-cloudradial-alignment.yml` (start here) | [GitHub](https://github.com/cloudradial/Automations/blob/main/scalepad-cloudradial-alignment/scalepad-cloudradial-alignment.yml) |
| Download `scalepad-cloudradial-alignment.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/scalepad-cloudradial-alignment/v1.1.0) |
| View `scalepad-cloudradial-alignment.agent.yml` (agent) | [GitHub](https://github.com/cloudradial/Automations/blob/main/scalepad-cloudradial-alignment/scalepad-cloudradial-alignment.agent.yml) |
| Download `scalepad-cloudradial-alignment.agent.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/scalepad-cloudradial-alignment/v1.1.0) |
| View `knowledge/scalepad-to-cloudradial-migration-map.md` (upload to Knowledge) | [GitHub](https://github.com/cloudradial/Automations/blob/main/scalepad-cloudradial-alignment/knowledge/scalepad-to-cloudradial-migration-map.md) |
| Download `knowledge/scalepad-to-cloudradial-migration-map.md` (right-click > Save link as) | [Raw file](https://raw.githubusercontent.com/cloudradial/Automations/main/scalepad-cloudradial-alignment/knowledge/scalepad-to-cloudradial-migration-map.md) |
| All files in this automation | [scalepad-cloudradial-alignment](https://github.com/cloudradial/Automations/tree/main/scalepad-cloudradial-alignment) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/scalepad-cloudradial-alignment) |

## How it works

> **Optional.** A migration only needs the [ScalePad to CloudRadial Sync](https://github.com/cloudradial/Automations/tree/main/scalepad-cloudradial-sync) workflow. Use this agent when the data is messy, unclear client matches, devices typed wrong, conflicting warranty dates, and you want a reviewed plan before applying.

The **judgment** half of a ScalePad Lifecycle Manager → CloudRadial migration: an **agent** that matches clients, reads both sides and returns a plan, plus a thin **workflow** that runs it with a goal. Grounded on a migration map so its field-level decisions are traceable.

The **bulk** half, devices, servers, installed software, assessments, roadmap and budget, deliverable PDFs, is the deterministic [ScalePad to CloudRadial Sync](https://github.com/cloudradial/Automations/tree/main/scalepad-cloudradial-sync) workflow, which follows every ScalePad page. The agent tells you what the sync will move and what needs a human; it makes at most 10 corrections itself.

It needs the `lifecycle-manager` (ScalePad) extension at **1.2.0 or later**: 1.0.0 returns only the first page of every ScalePad list.

## Pieces

| File | Type | Role |
|---|---|---|
| [`scalepad-cloudradial-alignment.agent.yml`](https://github.com/cloudradial/Automations/blob/main/scalepad-cloudradial-alignment/scalepad-cloudradial-alignment.agent.yml) | `automationsAgent` | The brain (v0.3.0). Reads ScalePad and CloudRadial, maps each item to its home, and returns a plan: one entry per phase for the Sync workflow (with the inputs to run), grouped skips, and up to 10 direct corrections. Publish it → slug `scalepad-cloudradial-alignment`. Dry-run by default. |
| [`scalepad-cloudradial-alignment.yml`](https://github.com/cloudradial/Automations/blob/main/scalepad-cloudradial-alignment/scalepad-cloudradial-alignment.yml) | `automationsWorkflow` | **Command: align.** One agent node, `autoApprove: false` (you approve each write). Static goal: the agent reads `mode`/`phase`/company from its input bag. |
| [`knowledge/scalepad-to-cloudradial-migration-map.md`](https://github.com/cloudradial/Automations/blob/main/scalepad-cloudradial-alignment/knowledge/scalepad-to-cloudradial-migration-map.md) | Knowledge | Section-by-section map (ScalePad → CloudRadial home → API/import route → policy-evaluable?), the endpoint field map, and the guardrails. Upload to Knowledge and ground the workflow's agent node on it. |

## Install / run

1. Upload `scalepad-cloudradial-alignment.agent.yml` on **Agents → Custom** (publishes slug
   `scalepad-cloudradial-alignment`).
2. Upload `knowledge/scalepad-to-cloudradial-migration-map.md` to a **Knowledge** folder.
3. Import `scalepad-cloudradial-alignment.yml` on **Workflows → Import**.
4. **Turn on grounding.** Open the workflow's agent node → **Ground on knowledge** → attach the
   map. Set **topK to about 10**, and use **Preview recall** to check that the endpoint field
   map and guardrails sections come back. Grounding lives on the node, not the agent, and
   can't be exported, so every install does this step.
5. **First run:** `mode: plan`, one company, by `companyId`, or `scalePadClientName` for the
   crosswalk. Review the `planned` array + `policySpecification`, then re-run `mode: apply`
   and approve writes in the Inbox.

## Run inputs

Nothing to wire after import. The workflow's **Run inputs** step reads the **Trigger input** box of the Run dialog (or a Routine's input), leaving it empty is fine, fills in every default, and is already bound to the agent's inputs. To change a run, send any of these fields as JSON, for example `{"companyId": 123, "mode": "plan"}`, and leave the rest out. An empty run plans for up to three crosswalked clients.

Every input is optional, the agent never stops to ask. Defaults are shown.

| Input | Default | Notes |
|---|---|---|
| `companyId` |, | CloudRadial company to align. |
| `scalePadClientName` |, | Or name the ScalePad client; it's matched through the crosswalk. |
| `mode` | `plan` | `apply` writes approved changes, and only when a company is named, a portfolio-wide `apply` runs as `plan`. The one exception is the warranty phase with `allCompanies` true. |
| `phase` | `all` | Which phase to review, the Sync's names: `devices`, `assets`, `software`, `assessments`, `roadmap`, `archive`. All of them come from the APIs. `warranty` is a separate standing job, see [Warranty phase](#warranty-phase). |
| `createPlaceholders` | `false` | Kept for compatibility. Missing devices are created by the Sync workflow (`createMissingDevices`); the agent flags any that look wrong first. |
| `maxCompanies` | `3` (`25` for `warranty`) | With no company named, how many crosswalked clients to plan for. |
| `allCompanies` | `false` | Warranty phase only. With no company named, `true` lets `apply` update every crosswalked client, up to `maxCompanies`. |
| `maxWarrantyWrites` | `150` | Warranty phase only. The most warranty dates written in one run; the next run carries on. |

Example first run: `{"mode":"plan","companyId":1,"phase":"devices"}`

**What it hands to the Sync workflow.** For devices, assets, software, assessments, roadmap and archive the plan carries one `planned` entry with `action: "workflow"` and the count, plus a single **`syncRun`**, the exact run input for the Sync, for example `{"companyId":123,"scalePadClientId":"…","mode":"plan","phases":"all"}`. Paste it as the Sync's run input. `phases` only ever uses the Sync's six names, initiatives and contracts are `roadmap`, deliverable PDFs are `archive`.

**Flexible assets come from ScalePad.** ScalePad hardware that isn't an endpoint (network, mobile and imaging devices) and devices with no serial number go to one flexible asset type per kind of device (**Network Devices**, **Mobile Devices**, **Printers & Imaging**, and so on) through the Sync's `assets` phase. For a one-off fix the agent uses the `cloudradial-v2-compliance` tools (0.2.1 or later, because 0.2.0's `cr_patch_flexible_asset` can't change anything). No IT Glue tooling is involved.

## Warranty phase

`phase: "warranty"` is a standing job for a Routine, usually weekly or monthly. It skips the normal plan and the `syncRun`, and only keeps warranty dates in CloudRadial aligned with ScalePad.

- **What it covers.** ScalePad workstations and servers. Virtual machines have no hardware warranty, and network, mobile and imaging devices live in flexible assets, so those are skipped and counted by reason.
- **How it matches.** By serial number, trimmed and upper-cased. A device with no serial is skipped.
- **What it writes.** Only the endpoint's `expirationDate`, through the `cloudradial-v2-endpoints` endpoint update (`PATCH /v2/endpoint/id/{companyEndpointId}`). It never uses `update-warranty`, because that starts a manufacturer lookup that can overwrite the ScalePad date.
- **When it writes.** A blank CloudRadial date is filled, and a different date is updated to ScalePad's, because ScalePad is the source of truth in this phase. A blank ScalePad date leaves CloudRadial alone, so a date is never cleared.
- **What it never does.** It never creates an endpoint (endpoints come from the RMM). Devices that are in ScalePad but not in CloudRadial are counted under `notInCloudRadial` with up to 20 example serials.
- **How much it writes.** In `apply`, up to `maxWarrantyWrites` per run, servers first, then workstations, oldest expiry first. When the cap is reached it reports `remaining` and the next run carries on. The 10-write limit for small corrections doesn't apply here.

For a whole portfolio, run it on a Routine with `{"phase":"warranty","mode":"apply","allCompanies":true}`. Run it once with `mode: plan` first and check the list of changes.

The output adds a `warranty` object: per company the counts (`matched`, `filled`, `updated`, `unchanged`, `scalePadBlank`, `notInCloudRadial`, `skipped`, `remaining`, `errors`), and up to 50 `changes` with the device, serial, old date and new date. `expirationDate` feeds the Warranty Coverage policy for workstations and servers.

## Confirm in your tenant

- **Extension slugs:** `lifecycle-manager` (ScalePad), `cloudradial-v2-companies`,
  `cloudradial-v2-endpoints`, `cloudradial-v2-services` (confirmed from the LifeCycle Manager
  migration workflow) and `cloudradial-v2-compliance` (flexible assets; 0.2.1 or later).
- **ScalePad paging:** with the catalog `lifecycle-manager` 1.0.0 every list returns only its first page, so counts come out low. Check the installed version is 1.2.0 or later.
- **Company mapping:** confirm the client resolves to a real client company, **not
  `companyId 1`** (the partner's own record). Check `clientsMapped[].matchConfidence`; if it
  falls back to 1 or lands in `unresolvedClients`, pass an explicit `companyId`.
- **Grounding:** the map only reaches the agent when the node's **Ground on knowledge** is on
  and the document's embedding status is *ready*. Without it the agent runs on its prompt
  alone, confirm with **Preview recall** before relying on a run. (As of 2026-09-25 the
  map in Nick's Test shows embedding *failed*, recall returns HTTP 500, and the node has
  grounding off.)
- The agent runs **dry-run by default**, see [Dry run and going live](#dry-run-and-going-live). Warranty/EOL
  writes go to endpoint `expirationDate` directly (never `update-warranty`).

## Dry run and going live

`scalepad-cloudradial-alignment.agent.yml` ships with `dryRunDefault: true`. In dry run the agent does all its reads and shows you each write it *would* make, but changes nothing. AutomationAI has **no dry-run switch** on the workflow's Agent node, the deployment, or the agent's page. The setting lives only in the agent file, so going live means re-importing it:

1. Open `scalepad-cloudradial-alignment.agent.yml` and change `dryRunDefault: true` to `dryRunDefault: false`. Leave everything else the same.
2. On **Agents → Custom → Import**, upload the edited file. Import is keyed on the slug, so it replaces the installed agent in place. Workflows that use it pick up the change on their next run; nothing needs re-publishing.
3. Run once and confirm it's live: any direct corrections (at most 10) should show as applied, not planned. Writes still need approval unless the Agent node has auto-approve on. Bulk changes always go through the Sync workflow, which has its own `mode`.
4. To go back to preview, set it to `true` and re-import.

The change applies to **every** workflow that uses this agent (the ScalePad to CloudRadial Alignment workflow). Keep the repo copy on `true`, so a fresh install always starts in preview.
