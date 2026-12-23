# Nudge Clients Who Haven't Replied, Then Close the Ticket

Tickets waiting on a client reply get a polite reminder on day 2 and day 4, then close with a notice on day 7. Stalled tickets stop piling up, and nobody on your team has to chase them by hand.

## See it in action

**1. AutomationAI finds tickets waiting on a client, sends reminders, and closes the ones that stay quiet.**

![The workflow in the AutomationAI designer: Find tickets in Waiting, Send reminders, Close with notice, then Internal note per action](media/01-designer.png)

**2. After a week with no reply, the client gets a polite closing notice and the ticket closes.**

![The HaloPSA ticket: the closing notice to the client says to reply if they still need help, and the private note above it says the ticket was closed after 8 days](media/02-ticket-closed.png)

These were live runs on a demo client's ticket in a HaloPSA sandbox. The first run sent the notice, and the next one closed the ticket. HaloPSA labels both notes "Private Note", but only the one with the crossed-out eye is hidden from the client. Other notes and staff names are hidden in the picture.

## What happens

**Once a day, in the background.** The automation looks at every ticket in your "waiting on client" status and works out how long each one has been waiting.

**Your clients get a short, friendly reminder.** On the reminder days, it adds a public note to the ticket, so your PSA emails the client. The reminder says the date the ticket will close if there's no reply.

**Then the ticket closes with a notice.** On the close day, the client gets a closing notice and the ticket is closed.

**Your team sees every step.** Each ticket it touches gets a technician-only note saying what was done, including anything it held back or couldn't do.

## What it protects

- **Urgent tickets are never closed automatically.** Critical and high priority (P1 and P2) tickets that reach the close day stay open, and a technician gets a note instead.
- **A client reply stops the clock.** If the client wrote the newest note, nothing is sent, and the ticket is flagged in the run summary so someone can move it on.
- **Clients never get the same reminder twice,** even if the automation runs again or two runs overlap.
- **Only waiting tickets are touched.** Tickets in any other status are left alone.
- **No notice, no close.** If the closing notice can't be posted, the ticket stays open.

## Works with

ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk.

- **Kaseya BMS:** you need to tell it which status to close tickets to. Kaseya BMS doesn't record who wrote a note, so a client reply restarts the wait instead of being flagged.
- **HaloPSA:** it won't close a ticket that has unfinished To-do items. The client still gets the closing notice, the run reports the problem, and the next run after the items are ticked closes the ticket without sending the notice again.
- **All PSAs:** some of the PSA connections haven't been proven in a live run yet, so start with a preview run (step 4 below).

## What you need

- AutomationAI, with your PSA connected on your runner
- A PSA login for the automation that can read tickets and notes, add public and internal notes, and change ticket status

## Set it up

**In AutomationAI:**

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/releases/tag/waiting-on-client-nudge/v1.0.2).
2. Go to **Workflows > Import** and upload it.
3. Click **Publish**, then **Deploy** to the runner that holds your PSA connection.
4. **Preview first.** Open **Test** and run it with preview turned on (the first step's test input already does this). It lists which tickets would get a reminder or be closed, and changes nothing.
5. **Schedule it.** Attach a daily **Routine** to the workflow.

**Optional settings.** You can change the reminder days and the close day, use your own "waiting" and "closed" status names, run it for one client only, or cap how many tickets it checks in one run. If the preview finds nothing, your waiting status probably has a different name in your PSA: set it to match.

**Test it.** Run it live for one test client, check the ticket in your PSA has the public reminder and an internal note, then run it again straight away and confirm nothing new was written.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/waiting-on-client-nudge#technical-details) cover how the days are counted, every setting and its default, the PSA permissions, and what still needs checking in each PSA.

---

## Technical details

**Formerly:** Waiting-on-Client Nudge (tracker 9.3) | **Marketplace ID:** AAI-00060 | **Type:** Workflow (PowerShell, no AI, runs on a schedule) | **Version:** 1.0.2

## Files

Each version is published as a release, with this automation's `.yml` file(s) attached. Download it from the [**release**](https://github.com/cloudradial/Automations/releases/tag/waiting-on-client-nudge/v1.0.2).

| What | Link |
|---|---|
| View `waiting-on-client-nudge.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/waiting-on-client-nudge/waiting-on-client-nudge.yml) |
| Download `waiting-on-client-nudge.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/waiting-on-client-nudge/v1.0.2) |
| All files in this automation | [waiting-on-client-nudge](https://github.com/cloudradial/Automations/tree/main/waiting-on-client-nudge) |
| Build source (`src/`) | [waiting-on-client-nudge/src](https://github.com/cloudradial/Automations/tree/main/waiting-on-client-nudge/src) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/waiting-on-client-nudge) |
| Works with | [Auto-Close Resolved](https://github.com/cloudradial/Automations/tree/main/auto-close-resolved) (same marker pattern) |
| Shared PSA code | [`_shared/psa.ps1` and `_shared/psa-tickets.ps1`](https://github.com/cloudradial/Automations/tree/main/_shared) |

## How it works

A Routine runs the workflow once a day. It works in ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk, using the PSA named by the `PSA-Type` secret.

`Start → Find tickets in Waiting → Send reminders → Close with notice → Internal note per action → End`

1. **Find tickets in Waiting** lists the tickets in the waiting status (`Waiting Customer` in ConnectWise by default) and reads each ticket's notes. It changes nothing. For each ticket it works out how long it has been waiting and what is due:
   - **A reminder** on each reminder day (2 and 4 by default). A missed day isn't made up: if the run was off and the ticket is now on day 5, it gets one reminder, not two.
   - **The closing notice and close** on the close day (7 by default).
   - **A hold** for P1 and P2 (critical and high priority) tickets that reach the close day. They are never closed automatically; a technician gets an internal note instead.
   - **Nothing** if the client wrote the newest note on the ticket. The run lists these in its warnings so someone can move the ticket on. Notes added by ServiceAI, or by HaloPSA's own System and Automation, are skipped when finding the newest note.
2. **Send reminders** posts each reminder as a **public note**, so the PSA emails the client. The reminder is short and polite, and says the date the ticket will close.
3. **Close with notice** posts the closing notice as a public note, then closes the ticket. If the notice can't be posted, the ticket stays open. If the close fails after the notice went out, the next run retries the close without sending the notice again.
4. **Internal note per action** writes a technician-only note on every ticket that had an action, including failures and holds, and returns the run summary.

**How it counts the days, and why it never sends the same reminder twice.** Every internal note this workflow writes ends with a marker such as `[waiting-nudge: day 2, waiting since 2026-10-05T16:49Z]`. The client never sees it: the public reminder and closing notice end with only an opaque `Ref: 1a2b3c4d` line, and the workflow writes the internal note with the marker right after each one. The wait starts at the latest of the ticket's newest note, its last update and (in Kaseya BMS) its last status change. After the first reminder, later runs read the start date from the marker, so the workflow's own notes don't restart the clock. A reminder for a day that already has a marker isn't sent again. A new note from a technician or the client starts a new wait; a note from ServiceAI doesn't. Don't edit or delete the markers.

**Safe to run again.** Because every run reads the markers first, rerunning the workflow (an Action Runs **Retry**, or the next Routine) never sends a reminder or closing notice twice and never closes a ticket twice. The public reminder and the closing notice also go through `Add-PsaNote -Marker`, which checks the ticket once more just before writing (for the opaque `Ref` line), so two runs that overlap still send the client one copy.

It only ever touches tickets whose status is exactly the waiting status. Tickets in any other status are left alone, even if the PSA's list filter returns them.

## Download & import

**Download the workflow:** [`waiting-on-client-nudge.yml`](https://github.com/cloudradial/Automations/releases/tag/waiting-on-client-nudge/v1.0.2)

Then in AutomationAI: **Workflows → Import**, upload the `.yml`, add the [required runner secrets](#required-runner-key-vault-secrets), **Publish**, **Deploy** to the runner that holds the secrets, and attach a daily **Routine** (the schedule isn't part of the export). Full steps are under [Import & test](#import--test).

## Inputs

All inputs are optional. A Routine sends no input, so every one has a default.

| Field | Default | What it does |
|---|---|---|
| `preview` | `false` | `true` lists what would happen and changes nothing. Use it for the first run. |
| `waiting_status_name` | per PSA: ConnectWise and Autotask `Waiting Customer`, HaloPSA `Waiting on User`, Kaseya BMS and Syncro `Waiting on Customer`, Zendesk `pending` | The exact status name your team uses for "waiting on the client". In Autotask, HaloPSA and Kaseya BMS the status number works too, and is needed when the API user can't list ticket statuses. |
| `reminder_days` | `2,4` | Days of waiting on which a reminder goes out. A comma list or a JSON list. |
| `close_day` | `7` | Day on which the closing notice goes out and the ticket closes. Must be after the last reminder day. |
| `close_status_name` | the PSA's usual closed status | The status to close to. Kaseya BMS needs this or the `KaseyaBMS-ClosedStatusId` secret. In Autotask, HaloPSA and Kaseya BMS the status number works too, and is needed when the API user can't list ticket statuses. |
| `company` | all companies | A PSA company name (exact) or PSA company id, to run for one client only. |
| `max_tickets` | `200` | Most tickets checked in one run (1 to 1000). The run warns when there were more. |
| `psa` | the `PSA-Type` secret | Overrides which PSA to use. |

The camelCase names from the tracker (`waitingStatusName`, `reminderDays`, `closeDay`) work too.

**Why `preview` and not `confirm`:** this card's job is to write to client tickets on a schedule with nobody watching, so the default is to act. `preview: true` is the dry-run switch. The first step's Test Input is `{"preview": true}`.

Bad input fails closed: the run stops with a plain sentence and writes nothing.

## Output

`status` (`success`, `incomplete` when any ticket had a problem, or `pending_confirmation` for a preview with work to do), `message` (one plain sentence), `internal_note` (one line per ticket, plus warnings), `public_note` (empty: this run spans many tickets), `ticket_id` (empty), `preview`, `counts` (`found`, `reminded`, `closed`, `held`, `skipped`, `client_replied`, `failed`), `actions` (one per ticket: what happened and any error), `skipped` and `warnings`.

## Required Runner Key Vault secrets

The same names as each PSA's catalog extension, so one set of secrets serves both.

| PSA | Secrets |
|---|---|
| All | `PSA-Type` (`connectwise`, `autotask`, `halopsa`, `kaseyabms`, `syncro` or `zendesk`) |
| ConnectWise PSA | `CW-ApiUrl`, `CW-CompanyID`, `CW-PublicKey`, `CW-PrivateKey`, `CW-ClientId` |
| Autotask | `Autotask-ApiUrl`, `Autotask-ApiIntegrationCode`, `Autotask-Username`, `Autotask-Secret`. Optional: `Autotask-NotePublishId`, `Autotask-NotePublicPublishId`, `Autotask-NoteTypeId` |
| HaloPSA | `Halo-ApiUrl`, `Halo-ClientId`, `Halo-ClientSecret`. Optional: `Halo-NoteOutcomeId`, `Halo-PublicNoteOutcomeId`, `Halo-ClosedStatusId` |
| Kaseya BMS | `KaseyaBMS-ApiUrl`, `KaseyaBMS-Username`, `KaseyaBMS-Password`, `KaseyaBMS-CompanyName`, `KaseyaBMS-NoteTypeId`, and `KaseyaBMS-ClosedStatusId` (or the `close_status_name` input) |
| Syncro | `Syncro-ApiUrl`, `Syncro-ApiKey` |
| Zendesk | `Zendesk-BaseUrl`, `Zendesk-Email`, `Zendesk-ApiToken` |

The PSA API account needs to read tickets and notes, add public and internal notes, and change ticket status. A missing permission stops the run with a plain sentence naming the HTTP status (for example `HTTP 403`) and the permission to add, before anything is written.

## Required Graph permissions

None. This workflow only talks to the PSA.

## Import & test

1. **Import** `waiting-on-client-nudge.yml` on **Workflows → Import**. Add the secrets above to the runner Key Vault, then **Publish** and **Deploy** to that runner.
2. **Preview.** Run it from **Test** with `{"preview": true}` (the first step's Test Input). Check `message` and `actions`: the right tickets, the right reminder day, and P1/P2 tickets held. If nothing is found, set `waiting_status_name` to your exact status name.
3. **One client live.** Run it with `{"company": "<one test client>"}` and check those tickets in the PSA: the reminder is a public note the client was emailed, and each ticket has an internal note.
4. **Run it again straight away.** Nothing new should be written. That proves a reminder is never sent twice.
5. **Schedule it.** Attach a daily **Routine** with no input (or with your own `reminder_days`, `close_day` and status names).

## Editing it

The four PowerShell steps are generated. Edit the files in `src/`, never the script inside the `.yml`:

| File | What it is |
|---|---|
| `src/1-find.ps1` to `src/4-notes.ps1` | The four steps |
| `src/common.ps1` | Marker, message text and step-to-step helpers |
| `src/build.js` | Assembles the `.yml`: pastes `_shared/psa.ps1` and `_shared/psa-tickets.ps1` (through `_shared/inject.js`), then `common.ps1`, into every step |
| `src/test.ps1`, `src/mock-psa.ps1` | Strict-mode harness against mock versions of all six PSAs |

```
cd waiting-on-client-nudge/src
npm install
node build.js                         # writes ../waiting-on-client-nudge.yml
pwsh -NoProfile -File test.ps1        # runs the shipped steps against the mock PSAs
```

## Version history

**Fixed in 1.0.2:** a waiting status given as a number found no tickets on HaloPSA, Autotask and Kaseya BMS when the status list could be read, although this page says a number works. The number is now turned into its name first. The run also stops with a plain sentence, before any client is written to, when the waiting status is already the status it would close to.

**Fixed in 1.0.1:** on HaloPSA, version 1.0.0 could remind a client who had already replied, and then close the ticket. It didn't recognise client replies that HaloPSA returns with a blank `who_type`, and the hidden notes ServiceAI adds after a reply also hid it. A ServiceAI note could also restart the wait, so the same reminder went out twice. Version 1.0.1 fixes these, and skips ServiceAI's notes on every PSA. It also retries a read that fails with HTTP 500. If you use 1.0.0, import this version again.

## Proven live

HaloPSA sandbox, 1.0.2, preview and real runs for one demo client (2026-12-23):

- **Status number and name.** Waiting status `4` and its name `With User` found the same ticket.
- **A client's reply.** That ticket was skipped, with a warning, because the client had already replied.
- **The closed status.** Waiting status `9`, HaloPSA's own closed status, stopped the run with a plain sentence.
- **A reminder.** A ticket on day 3 got one public reminder and an internal note. The next run sent nothing more.
- **A close that HaloPSA refused, then the retry.** A ticket on day 8 got its closing notice, but HaloPSA refused the close because of two unfinished To-do items. After they were ticked, the next run closed it (status 9, `Closed*`) and the client still had only one notice.

The two tickets were new, so their earlier start dates were set with an internal note in the workflow's own marker format. The day counting itself was not left to run for a week, and email delivery was not checked because the demo contact uses a `.example` address.

## Not yet proven live

The list calls and some note fields aren't in the build kit's PSA reference yet. Each has an `Unverified` comment in `_shared/psa-tickets.ps1` (`Find-PsaTickets`) or `_shared/psa.ps1` (`Get-PsaTicketNotes`, `Close-PsaTicket`). Check them on the first preview run in each PSA:

- **Default status names** are common defaults, not read from your PSA. In Autotask, HaloPSA and Kaseya BMS a wrong name stops the run with a list of the statuses that do exist; in the others the run just finds nothing.
- **ConnectWise:** the `dateEntered` condition; a note with a contact and no member counts as the client's.
- **Autotask:** the `TicketNotes` query and `createdByContactID` as the client marker; `lastActivityDate` as the update date.
- **HaloPSA:** the `status_id` list filter, `GET /api/Status`, `GET /api/Actions?ticket_id=`, and how a client's reply is told apart: `who_type` 2, or a blank `who_type` with no agent id. These worked in the 2026-12-23 runs, as did the reminder, the closing notice and the close.
- **Kaseya BMS:** the notes API doesn't say who wrote a note, so a client reply restarts the wait instead of being flagged.
- **Syncro:** a visible comment with no `user_id` counts as the client's.
- **Zendesk:** `organization:<id>` in search (results are re-checked anyway).
