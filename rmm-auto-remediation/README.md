# Fix Common Workstation Alerts Without a Technician

When Datto RMM raises an alert, this automation tries a safe fix on its own, checks that it worked, and closes the alert. Anything it can't fix safely becomes a ticket in your PSA, so nothing slips through.

## See it in action

**1. The shared RMM Agent tries the safe fix, and a separate step opens a ticket when one is needed.**

![The workflow in the AutomationAI designer: the Agent step, then Open PSA ticket](media/01-designer.png)

**2. When the fix isn't enough, your technicians get a ticket that says what was tried.**

![An Autotask ticket titled MER-LT-022 is still low on disk space after a cleanup, with a plain description and an internal RMM detail note giving the free space before and after](media/02-ticket.png)

The ticket is from a demo company in an Autotask sandbox. The alert and the agent's answer were made up for the picture; the ticket step is the real one.

## What happens

**A workstation runs low on disk space.** The automation runs your Datto disk cleanup on that device, waits for it to finish, and checks free space again. You approve the cleanup in your AutomationAI Inbox before it runs. If there's enough space afterwards, the alert is resolved and the before and after numbers are recorded. If not, the alert stays open and a ticket is opened.

**Any other alert, or any alert on a server.** Nothing is changed on the device. A ticket is opened in your PSA instead, with a short plain summary of what fired, what was checked and what's left to do.

Your clients just notice that small problems get fixed quickly, and your technicians only see the alerts that really need a person.

## What it protects

- **Servers are never fixed automatically.** A server alert always becomes a ticket.
- **You approve every fix.** The cleanup waits in your Inbox until you say yes.
- **It only acts on the alert that fired.** It never picks a different alert or device.
- **When in doubt, it opens a ticket.** If a fix fails or it's unsure, it hands the alert to your team rather than guessing.
- **Technical detail stays internal.** Device IDs, before and after numbers and errors go in an internal note on the ticket, not the summary.
- **Tickets are previewed until you switch them on.** Until then, each run tells you which ticket and company it would use, and opens nothing.

## Works with

- **RMM:** Datto RMM.
- **PSA:** ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk.
- **Real tickets proven on Autotask only:** a sandbox ticket was opened from a made-up alert. On another PSA, check the first real ticket.

## What you need

- AutomationAI, with Datto RMM and CloudRadial company lookup connected
- The [Safe Device Fixes and Patch Checks Through Your RMM](https://github.com/cloudradial/Automations/tree/main/rmm-agent) agent
- Your PSA and CloudRadial connection details saved on your AutomationAI runner
- A disk cleanup component in Datto RMM

## Set it up

**Once, in AutomationAI:**

1. Import the [agent](https://github.com/cloudradial/Automations/tree/main/rmm-agent) on **Agents > Custom > Import**, if it isn't installed already. When you deploy it, enter your Datto disk cleanup component.
2. **Download** the [workflow file](https://github.com/cloudradial/Automations/releases/tag/rmm-auto-remediation/v1.1.1).
3. Go to **Workflows > Import** and upload it.
4. Click **Publish**, then **Deploy**.
5. Open the workflow's **Properties > Webhook** and turn on **Enable webhook**. It arrives switched off.
6. In Datto RMM, point your alert webhook at the address AutomationAI gives you.
7. Add your PSA and CloudRadial details to your AutomationAI runner. The [technical details](https://github.com/cloudradial/Automations/tree/main/rmm-auto-remediation#install--run) list exactly what to add.

**Optional settings, on your runner:**

- A catch-all company in your PSA (for example your own) for alerts that can't be matched to a client. Without it, an unmatched alert stops with an error so you notice it.
- The board, queue or group new tickets go to.

**Going live.** The agent starts in preview, so fixes are only described, not run. When you're happy, switch the agent to live (see its [page](https://github.com/cloudradial/Automations/tree/main/rmm-agent#dry-run-and-going-live)) and switch tickets on.

**Test it.** Trigger a low-disk alert on a test workstation, approve the cleanup in your Inbox, then check the alert in Datto RMM and the run's result.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/rmm-auto-remediation#technical-details) cover how companies are matched, every runner setting, and how it was tested.

---

## Technical details

**Formerly:** RMM Auto-Remediation | **Marketplace ID:** AAI-00036 | **Type:** Workflow (agent plus one PowerShell step) | **Version:** 1.1.1

Workstation RMM alerts get a safe fix, a re-check and are resolved after you approve, and anything that can't be fixed safely becomes a ticket in your PSA: ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro or Zendesk.

## Files

Each version is published as a release, with this automation's `.yml` file(s) attached. Download it from the [**release**](https://github.com/cloudradial/Automations/releases/tag/rmm-auto-remediation/v1.1.1).

**Import in this order.** A workflow can't find its agent until the agent is imported.

1. Import the **RMM Agent** agent, [`rmm-agent.agent.yml`](https://github.com/cloudradial/Automations/blob/main/rmm-agent/rmm-agent.agent.yml) from [Safe Device Fixes and Patch Checks Through Your RMM](https://github.com/cloudradial/Automations/tree/main/rmm-agent), on **Agents → Custom → Import** (skip this if it's already installed).
2. Import [`rmm-auto-remediation.yml`](https://github.com/cloudradial/Automations/blob/main/rmm-auto-remediation/rmm-auto-remediation.yml) on **Workflows → Import**.

| What | Link |
|---|---|
| View `rmm-auto-remediation.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/rmm-auto-remediation/rmm-auto-remediation.yml) |
| Download `rmm-auto-remediation.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/rmm-auto-remediation/v1.1.1) |
| Needs the agent | [RMM Agent](https://github.com/cloudradial/Automations/tree/main/rmm-agent) (1.1.0 or later) |
| Source of the ticket step | [`src/`](https://github.com/cloudradial/Automations/tree/main/rmm-auto-remediation/src): `ticket.ps1`, `build.js`, `test.ps1` |
| All files in this automation | [rmm-auto-remediation](https://github.com/cloudradial/Automations/tree/main/rmm-auto-remediation) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/rmm-auto-remediation) |

## How it works

A webhook-triggered **workflow** that runs the shared **rmm-agent** to triage a Datto RMM
alert and, for a safe case, remediate it. The agent never opens tickets: when an alert needs a
person it returns the ticket text, and the **Open PSA ticket** step opens it in whichever of the
six PSAs the runner uses (`_shared/psa.ps1`). This is one of the rmm-agent "commands", see
[`../rmm-agent/README.md`](https://github.com/cloudradial/Automations/tree/main/rmm-agent) for the agent itself.

## Pieces

| File | Type | Role |
|---|---|---|
| [`rmm-auto-remediation.yml`](https://github.com/cloudradial/Automations/blob/main/rmm-auto-remediation/rmm-auto-remediation.yml) | `automationsWorkflow` | Built by `src/build.js`. **Agent** node (`agentSlug: rmm-agent`, `autoApprove: false`, you approve the fix, extensions `datto-rmm` and `cloudradial-v2-companies`): reads the alert and device; **servers are escalated, never remediated**; a workstation low-disk alert runs the cleanup component, polls to completion, re-checks free space, then resolves the alert or escalates. Any other alert is escalated. **Open PSA ticket** (PowerShell, `src/ticket.ps1`): when the agent escalates, opens the ticket and adds the technical detail as an internal note. |
| [`src/`](https://github.com/cloudradial/Automations/tree/main/rmm-auto-remediation/src) | source | `ticket.ps1` (edit this, then `node src/build.js`), `build.js`, and `test.ps1` (strict-mode checks on all six PSAs). |

## Install / run

1. Publish the agent from [`../rmm-agent`](https://github.com/cloudradial/Automations/tree/main/rmm-agent) (**Agents → Custom**, slug `rmm-agent`)
   and set its `cleanupComponentUid` variable on the deployment.
2. Import `rmm-auto-remediation.yml` on **Workflows → Import**.
3. Open **Properties → Webhook** and enable it (exports ship with it OFF), then point your
   Datto alert webhook at the generated hook.
4. Trigger payload: `alertUid` (required), plus `deviceUid` / `siteUid` (usually supplied).
5. Runner Key Vault secrets for the ticket step:
   - `PSA-Type` (`connectwise`, `autotask`, `halopsa`, `kaseyabms`, `syncro` or `zendesk`) and that PSA's secrets, the same names as its catalog extension (see `_shared/psa.ps1`).
   - `CloudRadial-BaseUrl`, `CloudRadial-PublicKey`, `CloudRadial-PrivateKey`, so the client's CloudRadial company name can be matched to its PSA company.
   - Optional `PSA-CompanyId`: a catch-all PSA company (for example your own) used when the client's company can't be matched. Without it, an unmatched alert fails the step so it isn't missed.
   - Optional `PSA-ServiceQueue`: the board, queue, team, issue type or group for the ticket.
   - `RMM-OpenTickets`: set it to `true` to open real tickets. Until then every run is a preview: the step looks up the company and says which ticket it would open, and opens nothing.

## Confirm in your tenant

- Extensions: `datto-rmm` and `cloudradial-v2-companies` on the agent node. No PSA extension is needed: the ticket step calls the PSA's API with the runner secrets above.
- **Company matching for the ticket:** the CloudRadial company the agent matched (by name in the PSA), then the Datto site name, then `PSA-CompanyId`.
- Dry run is set on the agent, not this workflow, see [Dry run and going live](https://github.com/cloudradial/Automations/blob/main/rmm-agent/README.md#dry-run-and-going-live). While the agent is in dry run, remediation only previews the cleanup job.
- Tickets have their own switch, the `RMM-OpenTickets` secret. The ticket step only opens a ticket when that secret is `true` and the agent didn't run as a preview; otherwise it says which ticket and company it would use. It doesn't rely on the agent alone, because the agent doesn't always report its own dry run.
- `autoApprove: false`, the cleanup job waits for your approval in the Inbox. Once `RMM-OpenTickets` is `true`, the escalation ticket is opened by the PowerShell step without a second approval, so an alert that needs a person always reaches your PSA.
- **Safety:** servers are never auto-remediated (ticket only); technical detail stays in the
  internal note.

## Tested

- `src/test.ps1`: 50 strict-mode checks on the ticket step, run exactly as it is in the `.yml`: a ticket on each of the six PSAs on the client's matched company, wrapped agent output, no escalation, preview (agent dry run, and `RMM-OpenTickets` not set), the site-name and `PSA-CompanyId` fallbacks, an unmatched company, a missing PSA, missing ticket fields and unreadable agent output.
- **Preview run on a real alert (2026-10-28, ConnectWise PSA):** an unexpected-shutdown alert on a workstation. The agent read that exact alert and device, didn't remediate (not a low-disk alert) and escalated with a plain summary and description. The ticket step looked up the company and returned a preview, with a warning that the device's Datto site ("Managed") matches no client, so a live run would need `PSA-CompanyId`. No ticket was opened.
- The first preview, before these fixes, found two problems: the agent node didn't receive the alert (now bound with `inputBindingsJson`), and the agent reported `dryRun: false` while in dry run (so tickets now have their own `RMM-OpenTickets` switch).
- **Real ticket (2026-12-29, Autotask sandbox):** with the agent step replaced by a made-up answer, the ticket step matched the demo client by name, opened the ticket at high priority and added the internal note. The agent and the ticket step haven't yet run together on a live alert that needed a ticket.
- The PSA calls come from `_shared/psa.ps1`; those marked `Unverified` there haven't been proven by a live run, so check the first real ticket in your PSA.
