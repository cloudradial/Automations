# Close Resolved Tickets Automatically After a Final Notice

Tickets that sit in Resolved for a few days are closed for you, after the client gets one last friendly notice. Your board only shows work that is really still open.

## See it in action

**1. AutomationAI finds tickets the client has gone quiet on.**

![The workflow in the AutomationAI designer: Find resolved tickets past threshold, Send final notice, then Close with internal note](media/01-designer.png)

**2. Your client gets a final notice, and the ticket closes.**

![An Autotask ticket, now Complete: a public note telling the client it is being closed, then an internal note saying why](media/02-ticket-notes.png)

This was a live run on an Autotask sandbox with a demo ticket. The sandbox has no Resolved status, so it watched Waiting Customer instead, with the wait set to 1 day. Other notes and staff names are hidden in the picture.

## What happens

Once a day, the automation looks for tickets that have been in your Resolved status, untouched, for 3 days.

- **Your client gets a final notice.** A short email on the ticket says it is being closed, and that they can reply if the problem isn't fixed.
- **The ticket closes.** Your team sees an internal note on the ticket saying it was closed automatically.
- **Replies are respected.** If the client replied after the ticket was resolved, the ticket is left open and listed for your team.

## What it protects

- **One notice per ticket, ever.** Running it again, or retrying a run, never emails the client a second time.
- **Old tickets are left alone.** Tickets resolved more than 30 days ago are skipped, so the first run doesn't email clients about work from months back.
- **Only resolved tickets are touched.** Open, waiting and closed tickets never change.
- **Nothing is half done.** If the notice can't be sent, the ticket stays resolved. If the close fails, your team gets a note saying so.

## Works with

ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk.

- **Autotask and Syncro:** their built-in "resolved" status is already a closed status, so use your own "waiting to close" status (for example Pending Close).
- **HaloPSA:** Halo won't close a ticket that still has open to-do items. The client gets the notice, the ticket stays put, and your team gets a note saying why.
- **Kaseya BMS:** it can't tell who wrote a note, so a client reply restarts the clock instead of stopping the close.
- **All PSAs:** some parts are not yet proven in a live run. Do a preview run first in each PSA.

## What you need

- AutomationAI, with your PSA connected
- A PSA API account that can read tickets, add notes and change ticket status

## Set it up

**In AutomationAI:**

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/releases/tag/auto-close-resolved/v1.0.2).
2. Go to **Workflows > Import** and upload it.
3. Click **Publish**, then **Deploy**.
4. **Preview it.** Run it once from **Test** with preview turned on (the test input is already set). It lists what it would do and changes nothing. If it finds nothing, set the status name to the exact name your team uses.
5. **Try one client.** Run it for one test client and check those tickets in your PSA: a notice the client was emailed, an internal note, and the ticket closed.
6. **Schedule it.** Attach a daily **Routine**.

You can change the number of days a ticket waits, the oldest tickets it will close, the status names, and limit it to one client.

**Test it.** Run it again straight away. Nothing new should be written.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/auto-close-resolved#technical-details) cover every setting, how each PSA handles it, and what is still being checked.

---

## Technical details

**Formerly:** Auto-Close Resolved (tracker 10.5) | **Marketplace ID:** AAI-00063 | **Type:** Workflow (PowerShell, no AI, runs on a schedule) | **Version:** 1.0.2

## Files

Each version is published as a release, with this automation's `.yml` file(s) attached. Download it from the [**release**](https://github.com/cloudradial/Automations/releases/tag/auto-close-resolved/v1.0.2).

| What | Link |
|---|---|
| View `auto-close-resolved.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/auto-close-resolved/auto-close-resolved.yml) |
| Download `auto-close-resolved.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/auto-close-resolved/v1.0.2) |
| All files in this automation | [auto-close-resolved](https://github.com/cloudradial/Automations/tree/main/auto-close-resolved) |
| Build source (`src/`) | [auto-close-resolved/src](https://github.com/cloudradial/Automations/tree/main/auto-close-resolved/src) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/auto-close-resolved) |
| Works with | [Waiting-on-Client Nudge](https://github.com/cloudradial/Automations/tree/main/waiting-on-client-nudge) (same marker pattern) |
| Shared PSA code | [`_shared/psa.ps1` and `_shared/psa-tickets.ps1`](https://github.com/cloudradial/Automations/tree/main/_shared) |

## How it works

A Routine runs the workflow once a day. It works in ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk, using the PSA named by the `PSA-Type` secret.

`Start → Find resolved tickets past threshold → Send final notice → Close with internal note → End`

1. **Find resolved tickets past threshold** lists the tickets in the resolved status (`Resolved` by default, `solved` in Zendesk) that nobody has touched for at least `resolved_days`, and reads each ticket's notes. It changes nothing.
   - **Left open:** a ticket whose newest note is from the client (they replied after it was resolved). The run lists these in its warnings. Notes added by ServiceAI, or by HaloPSA's own System and Automation, are skipped when finding the newest note. A technician's internal note still counts.
   - **Left alone:** tickets last touched more than `max_resolved_days` ago (30 by default). Without this, the first run would email clients about tickets resolved months ago. Raise it on purpose if you want to clear an old backlog.
2. **Send final notice** posts a short notice as a **public note**, so the PSA emails the client: the ticket is being closed, and they can reply if the problem isn't fixed. If the notice can't be posted, the ticket stays resolved.
3. **Close with internal note** writes a technician-only note, then closes the ticket, then returns the run summary. The note goes first because Zendesk refuses notes on a closed ticket. If the close fails, a second internal note says so.

**Never twice.** Every internal note this workflow writes ends with a marker such as `[auto-close-resolved: closed, resolved since 2026-10-04T16:49Z]`. The client never sees a marker: the final notice ends with only an opaque `Ref: 1a2b3c4d` line, and the internal "closed" note written right after it is how a later run knows the notice went out. If a close failed after the notice went out, a later run retries the close without sending the notice again. Because the workflow's own notes count as a touch, that retry happens once the ticket has again gone `resolved_days` untouched. Don't edit or delete the markers.

**Safe to run again.** A rerun (an Action Runs **Retry**, or the next Routine) reads the markers first, so it never sends the final notice twice. The final notice and the internal "closing" note also go through `Add-PsaNote -Marker`, which checks the ticket once more just before writing (for the notice, its opaque `Ref` line): a retried close doesn't repeat the "closing" note, and two runs that overlap send the client one notice.

It only ever touches tickets whose status is exactly the resolved status, and it never "closes" a ticket to the status it is already in.

## Download & import

**Download the workflow:** [`auto-close-resolved.yml`](https://github.com/cloudradial/Automations/releases/tag/auto-close-resolved/v1.0.2)

Then in AutomationAI: **Workflows → Import**, upload the `.yml`, add the [required runner secrets](#required-runner-key-vault-secrets), **Publish**, **Deploy** to the runner that holds the secrets, and attach a daily **Routine** (the schedule isn't part of the export). Full steps are under [Import & test](#import--test).

## Inputs

All inputs are optional. A Routine sends no input, so every one has a default.

| Field | Default | What it does |
|---|---|---|
| `preview` | `false` | `true` lists what would happen and changes nothing. Use it for the first run. |
| `resolved_status_name` | `Resolved` (Zendesk `solved`) | The exact status name your team uses for "fixed, waiting to close". In Autotask, HaloPSA and Kaseya BMS the status number works too, and is needed when the API user can't list ticket statuses. |
| `resolved_days` | `3` | Days a ticket must sit untouched in that status before it closes. |
| `max_resolved_days` | `30` | Tickets untouched for longer than this are left alone. Must be more than `resolved_days`. |
| `close_status_name` | the PSA's usual closed status | The status to close to: ConnectWise picks the board's closed status that isn't the resolved one, Autotask `Complete`, HaloPSA `Halo-ClosedStatusId` or 9, Kaseya BMS `KaseyaBMS-ClosedStatusId`, Zendesk `closed`. In Autotask, HaloPSA and Kaseya BMS the status number works too, and is needed when the API user can't list ticket statuses. |
| `company` | all companies | A PSA company name (exact) or PSA company id, to run for one client only. |
| `max_tickets` | `200` | Most tickets checked in one run (1 to 1000). The run warns when there were more. |
| `psa` | the `PSA-Type` secret | Overrides which PSA to use. |

**Why `preview` and not `confirm`:** this card's job is to write to client tickets on a schedule with nobody watching, so the default is to act. `preview: true` is the dry-run switch. The first step's Test Input is `{"preview": true}`.

**Syncro and Autotask:** in Syncro, `Resolved` is already the closed status, and in Autotask `Complete` is. If your resolved status is the closed one, the run stops and says so. Set `resolved_status_name` to the status your team uses for "fixed, waiting to close" (for example a custom `Pending Close`).

Bad input fails closed: the run stops with a plain sentence and writes nothing.

## Output

`status` (`success`, `incomplete` when any ticket had a problem, or `pending_confirmation` for a preview with work to do), `message` (one plain sentence), `internal_note` (one line per ticket, plus warnings), `public_note` (empty: this run spans many tickets), `ticket_id` (empty), `preview`, `counts` (`found`, `closed`, `skipped`, `client_replied`, `failed`), `actions` (one per ticket: what happened and any error), `skipped` and `warnings`.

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

1. **Import** `auto-close-resolved.yml` on **Workflows → Import**. Add the secrets above to the runner Key Vault, then **Publish** and **Deploy** to that runner.
2. **Preview.** Run it from **Test** with `{"preview": true}` (the first step's Test Input). Check `message` and `actions`. If nothing is found, set `resolved_status_name` to your exact status name.
3. **One client live.** Run it with `{"company": "<one test client>"}` and check those tickets in the PSA: a public final notice the client was emailed, an internal note, and the ticket closed (not still resolved).
4. **Run it again straight away.** Nothing new should be written.
5. **Schedule it.** Attach a daily **Routine** with no input (or with your own status names and `resolved_days`).

## Editing it

The three PowerShell steps are generated. Edit the files in `src/`, never the script inside the `.yml`:

| File | What it is |
|---|---|
| `src/1-find.ps1` to `src/3-close.ps1` | The three steps |
| `src/common.ps1` | Marker, notice text and step-to-step helpers |
| `src/build.js` | Assembles the `.yml`: pastes `_shared/psa.ps1` and `_shared/psa-tickets.ps1` (through `_shared/inject.js`), then `common.ps1`, into every step |
| `src/test.ps1`, `src/mock-psa.ps1` | Strict-mode harness against mock versions of all six PSAs |

```
cd auto-close-resolved/src
npm install
node build.js                         # writes ../auto-close-resolved.yml
pwsh -NoProfile -File test.ps1        # runs the shipped steps against the mock PSAs
```

## Version history

**Fixed in 1.0.2:** a resolved status given as a number found no tickets on HaloPSA when the status list could be read, although this page says a number works. In Autotask, HaloPSA and Kaseya BMS a number is now turned into its name first. These three also stop with a plain sentence, before any client is written to, when the resolved status is already the closed status.

**Fixed in 1.0.1:** on HaloPSA, version 1.0.0 could close a ticket after the client had replied to say it wasn't fixed. It didn't recognise client replies that HaloPSA returns with a blank `who_type`, and the hidden notes ServiceAI adds after a reply also hid it. Version 1.0.1 fixes both, and skips ServiceAI's notes on every PSA. It also retries a read that fails with HTTP 500. If you use 1.0.0, import this version again.

## Proven live

HaloPSA sandbox, 2026-12-23, one demo client:

- **Finding the tickets.** The status filter, the status list and the notes all read back correctly. Three tickets were found, and the two where the client had replied were left alone, in the preview and in the real run.
- **The final notice and the internal note** were written on the third ticket.
- **A refused close.** Halo answered "There are To-do items that haven't been completed", so the ticket stayed where it was, the run reported `incomplete`, and a second internal note gave the reason. A run straight afterwards sent nothing more.
- **The two 1.0.2 fixes.** Status number 21 found the same tickets as its name, and naming Halo's own closed status stopped the run before anything was written.

Autotask sandbox, 2026-12-23, one demo ticket in Waiting Customer (the sandbox has no Resolved status):

- **The whole close.** A preview, then a real run: the public final notice, the internal note, and the ticket set to Complete.

## Not yet proven live

The list calls and some note fields aren't in the build kit's PSA reference yet. Each has an `Unverified` comment in `_shared/psa-tickets.ps1` (`Find-PsaTickets`) or `_shared/psa.ps1` (`Get-PsaTicketNotes`, `Close-PsaTicket`). Check them on the first preview run in each PSA:

- **Default status names** are common defaults, not read from your PSA. In Autotask, HaloPSA and Kaseya BMS a wrong name stops the run with a list of the statuses that do exist; in the others the run just finds nothing.
- **ConnectWise:** the `lastUpdated` conditions; a note with a contact and no member counts as the client's.
- **Autotask:** `Resolved` isn't an out-of-box status. The run above didn't include a client reply, so still to prove: the `TicketNotes` query and `createdByContactID` as the client marker; `lastActivityDate` as the update date.
- **HaloPSA:** the `status_id` list filter, `GET /api/Status`, `GET /api/Actions?ticket_id=`, and how a client's reply is told apart: `who_type` 2, or a blank `who_type` with no agent id. These worked in the 2026-12-23 run. **Still to prove:** a close that Halo accepts, the retry after a refused close, and that Halo emails the final notice (it was saved as a note the client can see, using outcome 7 unless `Halo-PublicNoteOutcomeId` is set). Halo has no date filter here, so dates are checked after listing.
- **Kaseya BMS:** the notes API doesn't say who wrote a note, so a client reply after resolution restarts the clock instead of stopping the close. Most setups reopen a ticket when the client replies, which takes it out of Resolved.
- **Syncro:** a visible comment with no `user_id` counts as the client's.
- **Zendesk:** setting status `closed` through the API, and `organization:<id>` in search.
