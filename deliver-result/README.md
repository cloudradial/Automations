# Send Automation Results Wherever Your Team Works

Lets any automation finish by opening a ticket in your PSA, sending an email or handing the result back to ServiceAI, without rebuilding that step each time.

## See it in action

**One step opens the ticket. There is no AI in it, so it can't repeat itself.**

![The ticket workflow in the AutomationAI designer: Start, Create ticket once, then End](media/01-designer.png)

## What happens

This is a building block other automations use as their last step. When an automation has something to report (an audit, a briefing, an alert), it hands the result to one of two pieces:

- **A ticket in your PSA:** the **Create ticket once** step opens one ticket on the board or queue you choose, with an internal note for your team.
- **An email, or a reply through ServiceAI:** the **Deliver Result** agent sends the email through Postmark, or hands ServiceAI a client-friendly reply and a separate internal note.

## What it protects

- **One result, one ticket.** If the same automation runs again within an hour, it finds the first ticket and doesn't open another, even if someone or an AI triage tool has renamed it.
- **It starts in preview.** Until you turn on sending, it only describes the ticket or email it would create.
- **It never guesses where a ticket goes.** If the board, queue or company is missing or doesn't match, it stops and says so, even in preview.
- **The same priority every time.** You decide which PSA priority low, medium, high and critical land on.
- **It only uses your PSA.** If the PSA it's told to use isn't set up, it stops instead of using another one.
- **Private detail stays private.** Technical detail goes only in internal notes, never in what your client sees.

## Works with

ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk, plus Postmark for email and ServiceAI.

- **ConnectWise PSA, Autotask and Kaseya BMS** need a board or queue before tickets can be created.
- **Autotask** has been run live. The other five have only been tested against simulated PSAs, so check your first ticket.

## What you need

- AutomationAI, with your PSA connected to its runner, for tickets
- An AI provider, the Postmark extension and a verified sender address, for email
- An automation that has something to deliver, such as [Get a Weekly List of Warranty and Ownership Gaps](https://github.com/cloudradial/Automations/tree/main/weekly-fleet-audit)

## Set it up

**For tickets**

1. **Download** [`deliver-result-ticket.yml`](https://github.com/cloudradial/Automations/releases/tag/deliver-result/v2.0.0).
2. Go to **Workflows > Import** and choose the file.
3. Open **Create ticket once** and copy its script into a new **PowerShell Script** step at the end of your own automation. Set the step's retries to 0.
4. Have the step before it hand over the subject, body, company and board.
5. Run it once in preview and read the ticket it would open.

**For email or ServiceAI**

1. **Download** the [agent file](https://github.com/cloudradial/Automations/releases/tag/deliver-result/v2.0.0).
2. Go to **Agents > Custom > AI Generate**, open **Author manually or import a .yml**, and choose **Upload .yml**.
3. Connect Postmark, and add an **Agent** step that runs **Deliver Result** to your automation.
4. In that step, fill in the people to email, then run it once in preview.

**Upgrading from 1.x?** The agent no longer opens tickets. Move those automations to the ticket step, and take your PSA out of the agent step's allowed extensions.

## Optional settings

- **Priorities:** choose which PSA priority each level uses. Without this, it uses the PSA priority whose name matches the level.
- **How long a repeat counts as the same ticket:** 60 minutes unless you change it.
- **From address and message stream** for email.
- **Going live:** for tickets, have the step before pass `preview` as `false`. For email, re-import the agent with preview switched off.

**Test it.** Run it in preview for Contoso and check the company, board and priority. Then go live, run it twice, and confirm there is still only one ticket.

## Need more detail?

See the [technical details](https://github.com/cloudradial/Automations/tree/main/deliver-result#technical-details) for the inputs, how each PSA is handled, and how preview and going live work.

---

## Technical details

**Formerly:** Deliver Result | **Marketplace ID:** AAI-00039 | **Type:** Workflow (PowerShell) + Agent | **Version:** 2.0.0

## Files

Each version is published as a release, with this automation's `.yml` files attached. Download them from the [**release**](https://github.com/cloudradial/Automations/releases/tag/deliver-result/v2.0.0).

| What | Link |
|---|---|
| Ticket workflow, `deliver-result-ticket.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/deliver-result/deliver-result-ticket.yml) / [Release](https://github.com/cloudradial/Automations/releases/tag/deliver-result/v2.0.0) |
| Email and ServiceAI agent, `deliver-result.agent.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/deliver-result/deliver-result.agent.yml) / [Release](https://github.com/cloudradial/Automations/releases/tag/deliver-result/v2.0.0) |
| Ticket step source, build and tests | [src](https://github.com/cloudradial/Automations/tree/main/deliver-result/src) |
| Used by | [Get a Weekly List of Warranty and Ownership Gaps](https://github.com/cloudradial/Automations/tree/main/weekly-fleet-audit) (email) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/deliver-result) |

## Why tickets moved out of the agent

On 2026-12-23, a live run of agent 0.5.0 on an Autotask sandbox created 25 copies of the same ticket and stopped only at the 25-turn limit. Its instructions already said never to repeat a create call, so wording can't guarantee it. Version 2.0.0 opens tickets from a script with one create call, outside any loop, with AutomationAI retries off. The agent (1.0.0) returns `failed` for `channel: psa`.

That refusal is still an instruction to an AI. What makes it certain is leaving PSA extensions out of the Agent node's `allowedExtensions`, so it has no ticket tools at all.

## The ticket step

It reads the output of the step before it (or the run input, when run on its own). Values of `null` and unfilled `@tokens` count as empty.

| Input | Required | What it does |
|---|---|---|
| `subject`, `body` | Yes | Title and description. HTML becomes plain text. |
| `companyId`, `companyIdentifier` or `companyName` | One of them | The PSA's company number, the ConnectWise identifier, or the exact name (any case). A name that matches none or several stops the run. |
| `defaultBoard` | ConnectWise PSA, Autotask, Kaseya BMS | Board, queue, HaloPSA team, Syncro issue type or Zendesk group, by id or name (Kaseya BMS: id only). |
| `preview` | No | Previews unless it is exactly `false` (`no` and `0` also work). |
| `psa` | No | Which PSA, if the runner has more than one. Otherwise the runner's `PSA-Type`. |
| `priority` | No | low, medium (also normal, or empty), high, critical (also urgent or emergency). |
| `priorityMap` | No | Level to PSA priority id or exact name, for example `{"low":"4","medium":"3","high":"2","critical":"1"}`. A value the PSA doesn't have stops the run. Kaseya BMS takes ids only. |
| `internalNote` | No | Added as an internal note. If it fails, the ticket stands and `warnings` says so. |
| `dueDateTime` | No | Autotask only. Without it: 6 hours for critical, 1 day for high, 3 for medium, 7 for low. |
| `cc` | No | ConnectWise PSA, HaloPSA and Zendesk only; left out with a warning elsewhere. Not yet run live. |
| `duplicateMinutes` | No | How far back to look for the same result. Default 60. 0 turns the check off. |
| `deliveryKey` | No | Your own id for the result, used instead of the title to recognise a repeat. |

**Output:** `status` (`preview`, `created`, `duplicate` or `failed`), `delivered`, `message`, `ticketId`, `ticketUrl`, `noteAdded`, `ticket` (what was or would be sent) and `warnings`. A `failed` run also fails the step.

**How a repeat is recognised.** The description ends with a short code such as `Ref: 40a4a309`, made from the company and the title (or `deliveryKey`), and the internal note carries the same code. Before creating, the step looks through the company's tickets from the last `duplicateMinutes` for the same title, that code in the description, or that code in a note. If that search fails, it still opens the ticket, with a warning. Two runs at the same moment can each open one, so don't start the same automation twice in parallel.

**If the PSA doesn't answer.** The create is never sent again after an error. The step searches for the ticket instead, returns it if it was saved, and otherwise fails and tells you to check the PSA. The one exception is "too many requests" (HTTP 429), where the PSA refused the call, so it waits and retries.

**Secrets:** the same runner Key Vault names as each PSA's extension, plus optional `PSA-Type`. Kaseya BMS notes need `KaseyaBMS-NoteTypeId`. On Autotask, note type and publish ids are found by label; set `Autotask-NoteTypeId` and `Autotask-NotePublishId` to choose them. `noteTypeId` and `notePublishId` are no longer inputs.

### What was tested

- **Offline:** `src/test.ps1` runs the built step against all six simulated PSAs: preview, one create, a repeat, a repeat after a rename, a save that answered with an error, a refused create, and each setup mistake.
- **Live, Autotask sandbox, 2026-12-28:** preview wrote nothing. The live run opened one ticket with its internal note. An AI triage tool then renamed the ticket, and repeating the run in preview and live both returned the first ticket and opened nothing. An earlier build matched on the title alone and did open a second ticket after such a rename, which is why the code exists.
- **Not run live:** ConnectWise PSA, HaloPSA, Kaseya BMS, Syncro and Zendesk.

To change the step, edit `src/create-ticket.ps1`, then run `node src/build.js` and `pwsh src/test.ps1`.

## The email and ServiceAI agent

Slug `deliver-result`, v1.0.0. Requires the **Postmark** extension (catalog `postmark` 1.0.0, secrets `Postmark-ServerToken`, `Postmark-FromEmail`, `Postmark-ApiUrl`). Add an **Agent** node with `agentSlug: deliver-result`, set `allowedExtensions` to `postmark` only, and pass:

| Channel | Pass | What happens |
|---|---|---|
| `email` | `subject`, `body`, `toEmail`, and optionally `cc`, `fromEmail` (empty uses `Postmark-FromEmail`) and `messageStream` (default `outbound`) | Sends one email through Postmark |
| `serviceai` | `subject`, `body`, and optionally `internalNote` and `ticketId` | Sends nothing. Returns `status`, `public_note`, `internal_note` and `ticket_id` for the calling Triage Action to post |

AutomationAI has no screen for agent variables, and in testing a variable's value didn't reach the agent, so pass the setup as inputs.

**Email still goes through an AI agent.** It is told to send at most once, but as the ticket problem showed, an instruction isn't a guarantee. For a first live run, keep `autoApprove: false` on the Agent node so you approve the send.

## Dry run and going live

**Tickets:** pass `preview: false` from the step before. Nothing needs re-importing, and it affects only that automation.

**Email:** `deliver-result.agent.yml` ships with `dryRunDefault: true`: it describes the email and sends nothing. AutomationAI has **no dry-run switch** on the Agent node, the deployment or the agent's page, so going live means re-importing the file:

1. Open `deliver-result.agent.yml` and change `dryRunDefault: true` to `dryRunDefault: false`.
2. On **Agents → Custom → AI Generate → Author manually or import a .yml**, choose **Upload .yml**, pick the edited file and choose **Overwrite**. It replaces the installed agent in place.
3. Run once with `autoApprove: false` on the calling Agent node, approve one send only, and confirm the output carries a real `emailMessageId`.
4. To go back to preview, set it to `true` and re-import.

The change applies to **every** workflow that calls this agent. Keep the repo copy on `true`, so a fresh install always starts in preview.
