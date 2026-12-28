# Send Automation Results Wherever Your Team Works

Lets any automation finish by opening a ticket in your PSA, sending an email or handing the result back to ServiceAI, without rebuilding that step each time.

## See it in action

**1. One step opens the ticket or sends the email. There is no AI in it, so it can't repeat itself.**

![The ticket workflow in the AutomationAI designer: Start, Create ticket once, then End](media/01-designer.png)

**2. Your team gets one ticket, with an internal note.**

![An Autotask ticket for a demo client: the message for the client in the description, and an internal note telling the team to quote a storage add-on](media/02-ticket.png)

This was a live run on an Autotask sandbox with a demo client. The sandbox's own AI triage then shortened the title and set the issue type. Running it again still found this ticket and didn't open another. Other notes are hidden in the picture.

## What happens

This is a building block other automations use as their last step. When an automation has something to report (an audit, a briefing, an alert), it hands the result to one of three pieces:

- **A ticket in your PSA:** the **Create ticket once** step opens one ticket on the board or queue you choose, with an internal note for your team.
- **An email:** the **Send email once** step sends one email to the people you name, through Postmark.
- **A reply through ServiceAI:** the **Deliver Result** agent hands ServiceAI a client-friendly reply and a separate internal note, when ServiceAI started the automation.

## What it protects

- **One result, one ticket or email.** If the same automation runs again within an hour, it finds the first one and doesn't send another, even if someone or an AI triage tool has renamed the ticket.
- **It starts in preview.** Until you turn on sending, the ticket and email steps only describe the ticket or email they would send.
- **It never guesses where a ticket goes.** If the board, queue or company is missing or doesn't match, it stops and says so, even in preview.
- **The same priority every time.** You decide which PSA priority low, medium, high and critical land on.
- **It only uses your PSA.** If the PSA it's told to use isn't set up, it stops instead of using another one.
- **Private detail stays private.** Technical detail goes only in internal notes, never in what your client sees.

## Works with

ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk, plus Postmark for email and ServiceAI.

- **ConnectWise PSA, Autotask and Kaseya BMS** need a board or queue before tickets can be created.
- **Autotask** has been run live. The other five have only been tested against simulated PSAs, so check your first ticket.

## What you need

- AutomationAI, with your PSA's details on its runner, for tickets
- A Postmark account with a verified sender address, for email
- An AI provider, only for ServiceAI replies
- An automation that has something to deliver, such as [Get a Weekly List of Warranty and Ownership Gaps](https://github.com/cloudradial/Automations/tree/main/weekly-fleet-audit)

## Set it up

**For tickets or email**

1. **Download** [`deliver-result-ticket.yml` or `deliver-result-email.yml`](https://github.com/cloudradial/Automations/releases/tag/deliver-result/v2.0.0).
2. Go to **Workflows > Import** and choose the file.
3. Open **Create ticket once** or **Send email once**, and copy its script into a new **PowerShell Script** step at the end of your own automation. Set the step's retries to 0.
4. Have the step before it hand over the subject and body, plus the company and board for a ticket, or the people to email.
5. Run it once in preview and read what it would send.

**For ServiceAI**

1. **Download** the [agent file](https://github.com/cloudradial/Automations/releases/tag/deliver-result/v2.0.0).
2. Go to **Agents > Custom > AI Generate**, open **Author manually or import a .yml**, and choose **Upload .yml**.
3. Add an **Agent** step that runs **Deliver Result** to your automation.

**Upgrading from 1.x?** The agent no longer opens tickets or sends email. Move those automations to the new steps **before** you import the new agent. If you use Get a Weekly List of Warranty and Ownership Gaps, update it to 1.2.0 first.

## Optional settings

- **Priorities:** choose which PSA priority each level uses. Without this, it uses the PSA priority whose name matches the level.
- **How long a repeat counts as the same ticket or email:** 60 minutes unless you change it.
- **From address and message stream** for email.
- **Going live:** have the step before pass `preview` as `false`.

**Test it.** Run it in preview for Contoso and check the company, board and priority. Then go live, run it twice, and confirm there is still only one ticket or email.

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
| Email workflow, `deliver-result-email.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/deliver-result/deliver-result-email.yml) / [Release](https://github.com/cloudradial/Automations/releases/tag/deliver-result/v2.0.0) |
| ServiceAI agent, `deliver-result.agent.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/deliver-result/deliver-result.agent.yml) / [Release](https://github.com/cloudradial/Automations/releases/tag/deliver-result/v2.0.0) |
| Source, build and tests | [src](https://github.com/cloudradial/Automations/tree/main/deliver-result/src) |
| Used by | [Get a Weekly List of Warranty and Ownership Gaps](https://github.com/cloudradial/Automations/tree/main/weekly-fleet-audit) (email step) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/deliver-result) |

## Why tickets and email moved out of the agent

On 2026-12-23, a live run of agent 0.5.0 on an Autotask sandbox created 25 copies of the same ticket and stopped only at the 25-turn limit. Its instructions already said never to repeat a create call, so wording can't guarantee it. Email had the same weakness, so version 2.0.0 does both from scripts: one create or send call, outside any loop, with AutomationAI retries off. The agent (1.0.0) returns `failed` for `channel: psa` and `channel: email`.

That refusal is still an instruction to an AI. What makes it certain is leaving the Agent node's `allowedExtensions` empty, so it has no tools at all.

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

## The email step

It reads the output of the step before it, the same way.

| Input | Required | What it does |
|---|---|---|
| `subject`, `body` | Yes | The email. An HTML body is sent as HTML, anything else as plain text. |
| `toEmail` | Yes | A list, or one text with commas or semicolons. An invalid address stops the run. Up to 50 people with `cc`. |
| `cc` | No | Same format. |
| `preview` | No | Previews unless it is exactly `false` (`no` and `0` also work). |
| `fromEmail`, `messageStream` | No | A verified Postmark sender (default: the `Postmark-FromEmail` secret) and stream (default `outbound`). |
| `duplicateMinutes` | No | How far back to look for the same email. Default 60. 0 turns the check off. |
| `deliveryKey` | No | Your own id for the result, used instead of the subject and body to recognise a repeat. |

**Output:** `status` (`preview`, `sent`, `duplicate` or `failed`), `delivered`, `message`, `emailMessageId`, `email` (sender, people and subject) and `warnings`. A `failed` run also fails the step.

**How a repeat is recognised.** Each email carries a code as Postmark metadata (`deliverref`), made from the people plus the subject and body. The step searches Postmark for that code first. The same subject with new content, or the same content to other people, is a new email. If the search fails, it still sends, with a warning. A run started within seconds of another can miss it, because Postmark doesn't say how quickly new email shows up in its search.

**If Postmark doesn't answer.** The email is never sent again after an error. The step looks for it in Postmark for 30 seconds, and otherwise fails and tells you to check there.

**Secrets:** `Postmark-ServerToken`, `Postmark-FromEmail` and optional `Postmark-ApiUrl` in the runner Key Vault. The Postmark extension isn't needed.

## What was tested

- **Offline:** `src/test.ps1` runs the built ticket step against all six simulated PSAs: preview, one create, a repeat, a repeat after a rename, a save that answered with an error, a refused create, and each setup mistake. `src/test-email.ps1` does the same for email with a simulated Postmark.
- **Tickets, live on an Autotask sandbox, 2026-12-28:** preview wrote nothing. The live run opened one ticket with its internal note. An AI triage tool then renamed the ticket, and repeating the run in preview and live both returned the first ticket and opened nothing. An earlier build matched on the title alone and did open a second ticket after such a rename, which is why the code exists.
- **Email, live through Postmark, 2026-12-28:** the step ran inside Weekly Fleet Audit. Preview sent nothing. The live run sent one email, and repeating the run in preview and live both recognised it and sent nothing. The standalone workflow ran in preview only.
- **Agent, live, 2026-12-28:** with no extensions allowed, it refused an email request and returned the ServiceAI reply correctly.
- **Not run live:** tickets on ConnectWise PSA, HaloPSA, Kaseya BMS, Syncro and Zendesk, and `cc` on either step.

To change a step, edit `src/create-ticket.ps1` or `src/send-email.ps1`, then run `node src/build.js` and both tests. Weekly Fleet Audit embeds `send-email.ps1`, so rebuild it too: `node ../weekly-fleet-audit/src/build-audit.js`.

## The ServiceAI agent

Slug `deliver-result`, v1.0.0. Add an **Agent** node with `agentSlug: deliver-result`, leave `allowedExtensions` empty, and pass `channel: serviceai`, `subject`, `body`, and optionally `internalNote` and `ticketId`. It sends nothing. It returns `status`, `public_note`, `internal_note` and `ticket_id` for the calling Triage Action to post.

Since it never writes anything, dry run makes no difference, and there is nothing to switch on to go live.
