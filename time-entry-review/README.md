# Catch Missing and Low-Detail Time Before It Costs You a Bill

Every morning, your service manager gets one short email listing yesterday's closed tickets where time is missing, too thin to bill from, or not marked billable. Your team fixes the time before invoices go out.

## See it in action

**1. AutomationAI checks the tickets closed that day.**

![The workflow in the AutomationAI designer: Read inputs, Find closed tickets, Review time entries, then Email the service manager](media/01-designer.png)

**2. Your service manager gets the tickets with missing time.**

![The email report: one demo ticket closed in HaloPSA on 2026-12-21 with no time logged](media/02-email-report.png)

This was a live run on a HaloPSA sandbox with a demo client. It only read tickets and changed nothing.

## What happens

**Each morning, one email.** The automation looks at every ticket closed the day before and flags three things:

- **No time logged.** The ticket was closed with no time on it.
- **Short notes.** A time entry note is too short to bill from (under 20 characters unless you change it).
- **No billable choice.** A time entry was never marked billable or not billable.

The email is a plain table: ticket, company, summary, technician, what's wrong and hours. Your technicians fix the entries in your PSA as usual. Your clients don't see anything.

## What it protects

- **It never changes a ticket.** It only reads your PSA. All fixes are made by your team.
- **No AI guessing.** The rules are fixed, so the same ticket always gets the same result.
- **Nothing is lost if email isn't set up.** The list is kept in the run results instead.

## Works with

ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk.

- **Syncro:** when a ticket has no timer, labour line items count as time.
- **Zendesk:** Zendesk has no built-in time entries. If you use the Zendesk Time Tracking app, it can flag tickets closed with no tracked time. Short notes and billable choices can't be checked. Without that app, the check isn't supported.

## What you need

- AutomationAI, with your PSA connected (with read access to tickets and time entries)
- Postmark, connected in AutomationAI, to send the email
- The service manager's email address

## Set it up

**Once, in AutomationAI:**

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/releases/tag/time-entry-review/v1.0.0).
2. Go to **Workflows > Import** and upload it.
3. Click **Publish**, then **Deploy** to the runner that holds your PSA and Postmark connections.
4. Save the service manager's email address on that runner, so a scheduled run knows who to send to.
5. Go to **Routines > New**, pick this workflow and choose a daily schedule, for example 7:00 each morning. The schedule isn't part of the download, so add it after each import.

You can also choose a different day, a time zone, one company only, or a different note length when you run it by hand. A scheduled run reviews yesterday in UTC.

**Test it.** Run it by hand for a day you know had closed tickets, sent to your own email. Check that each flagged ticket really is missing time, has a short note or has no billable choice.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/time-entry-review#technical-details) cover where each PSA keeps its time, every setting and how to test it.

---

## Technical details

**Marketplace ID:** AAI-00051 | **Type:** Workflow (run daily by a Routine, or by hand) | **Version:** 1.0.0

Every morning, email the service manager a plain list of yesterday's closed tickets that have no time logged, time notes too short to bill from, or time entries with no billable setting.

## Files

Each version is published as a release, with `time-entry-review.yml` attached. Download it from the [**release**](https://github.com/cloudradial/Automations/releases/tag/time-entry-review/v1.0.0).

| What | Link |
|---|---|
| Download `time-entry-review.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/time-entry-review/v1.0.0) |
| View the current source | [`time-entry-review.yml`](https://github.com/cloudradial/Automations/blob/main/time-entry-review/time-entry-review.yml) |
| Step sources, build script and test harness | [src/](https://github.com/cloudradial/Automations/tree/main/time-entry-review/src) |
| All files in this automation | [time-entry-review](https://github.com/cloudradial/Automations/tree/main/time-entry-review) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/time-entry-review) |

## How it works

The workflow reads your PSA and **never changes a ticket**. It works with ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk. No AI step is used; the rules are fixed.

Steps: **Read inputs > Find closed tickets > Review time entries > Email the service manager.**

1. **Read inputs** picks the day to review: `date`, or yesterday when no date is given. The day runs from midnight to midnight in `timezone` (UTC when no time zone is given).
2. **Find closed tickets** lists every ticket closed on that day, across all companies in the PSA (or one company when `company_id` is given). Where the PSA lists only ids, it looks up the company and technician names once each (a failed lookup shows "Company 5" or "Technician 29").
3. **Review time entries** reads each ticket's time and flags three things:
   - **No time logged:** the ticket was closed with no time entry, or only zero-hour entries.
   - **Short note:** a time entry whose note is shorter than `min_note_chars` characters (20 by default). When a PSA has both a note and an internal note on the entry, the longer one counts.
   - **No billable setting:** a time entry that has no billable choice set, in PSAs that have one.
4. **Email the service manager** sends one plain table (ticket, company, summary, technician, issue, hours, detail) through Postmark to the `to` addresses. If Postmark isn't set up, or there's no recipient, nothing is sent and the table stays in the run output as `report_html` and `report_text`.

Where each PSA keeps its time:

| PSA | Time entries read from | Billable setting |
|---|---|---|
| ConnectWise PSA | `/time/entries` charged to the ticket | `billableOption` (Billable, Do Not Bill, No Charge) |
| Autotask | `TimeEntries` for the ticket | `isNonBillable` |
| HaloPSA | The ticket's actions that have `timetaken` | Charge hours versus non-charge hours on the action |
| Kaseya BMS | Time logs for the ticket | `IsBillable` |
| Syncro | The ticket's timers. When a ticket has no timer, labour line items (a name containing labour, hour or time) count as time. | The timer's `billable` |
| Zendesk | **Zendesk has no native time entries.** If you use the Zendesk Time Tracking app, give its "Total time spent (sec)" field id as `zendesk_time_field_id`, and tickets closed with no tracked time are flagged. Notes and billable settings aren't available. Without that field id the run says the check isn't supported and ends `incomplete`. | Not available |

## Download & import

**Download the workflow:** [`time-entry-review.yml`](https://github.com/cloudradial/Automations/releases/tag/time-entry-review/v1.0.0)

Then in AutomationAI: **Workflows > Import**, upload the `.yml`, add the [required runner secrets](#required-runner-key-vault-secrets), then publish and deploy it to the runner that holds your PSA secrets. **Attach a daily Routine after import** (the schedule isn't part of the export). Full steps are under [Import & test](#import--test).

## Required runner Key Vault secrets

| Secret | Needed for |
|---|---|
| `PSA-Type` plus that PSA's secrets (`CW-*`, `Autotask-*`, `Halo-*`, `KaseyaBMS-*`, `Syncro-*` or `Zendesk-*`) | Reading tickets and time. Same names as the PSA's catalog extension. |
| `Postmark-ServerToken`, `Postmark-FromEmail` | Sending the email. Same names as the Postmark extension and Deliver Result. `Postmark-FromEmail` must be a verified Postmark sender. |
| `Postmark-ApiUrl` | Optional. Defaults to `https://api.postmarkapp.com`. |
| `ServiceManager-Email` | Optional. Who gets the email when the run has no `to` input, which is how a Routine runs. |

The PSA API account needs **read** access to tickets and time entries. If it can't read them, the run stops with a sentence saying so, for example: "The ConnectWise API account isn't allowed to read time entries (HTTP 403). Give it read access to time entries and run again."

## Required Graph permissions

None. This workflow doesn't use Microsoft Graph.

## Inputs

All inputs are optional. A daily Routine sends none, so it reviews yesterday (UTC) with the defaults.

| Input | Default | Meaning |
|---|---|---|
| `date` | yesterday | The day to review, as `yyyy-MM-dd`. It can't be in the future or more than a year ago. |
| `timezone` | UTC | The time zone the day is counted in, for example `Eastern Standard Time` or `America/New_York` |
| `min_note_chars` | `20` | A time entry note shorter than this is flagged. `0` turns the check off. |
| `check_billable` | `true` | Flag time entries with no billable setting |
| `to` | `ServiceManager-Email` secret | Comma-separated email addresses for the report |
| `company_id` | empty | Review only this PSA company (the PSA's own company id) |
| `zendesk_time_field_id` | empty | Zendesk only: the Time Tracking app's "Total time spent (sec)" ticket field id |
| `max_tickets` | `500` | Stop after this many closed tickets (a warning says so) |
| `psa` | `PSA-Type` secret | `connectwise`, `autotask`, `halopsa`, `kaseyabms`, `syncro` or `zendesk` |

There's no `confirm` input, because this workflow never writes to the PSA.

## Output

`status` (`success`, `incomplete` when Zendesk time can't be checked, `error` when the PSA can't be read), `message`, `public_note` (empty; nothing here is client-facing), `internal_note`, `ticket_id` (empty), `actions`, `warnings`, plus `date`, `timezone`, `counts` (`tickets_closed`, `tickets_checked`, `no_time`, `short_note`, `missing_billable`, `entries_read`, `unreadable`), `findings` (one row per flagged ticket or time entry), `emailed_to`, `report_html` and `report_text`.

## Import & test

1. AutomationAI > **Workflows > Import** `time-entry-review.yml`. **Publish** and **deploy** it to the runner that holds your PSA and Postmark secrets.
2. Run it by hand with a day you know had closed tickets, for example `{"date": "2026-10-07", "to": "you@example-msp.com"}`. Check the email against the PSA: each flagged ticket should really have no time, a short note, or no billable setting. Nothing in the PSA changes.
3. **Attach a Routine:** Routines > New, pick this workflow and a daily schedule (for example `0 7 * * *`, 07:00 UTC). A Routine sends no input, so set the `ServiceManager-Email` secret, and remember the day is counted in UTC unless you run it with a `timezone`. A Routine runs the deployed version, so redeploy after every edit.

To change the steps, edit `src/*.ps1`, then run `node src/build.js` (it pastes in `_shared/psa.ps1`, `_shared/psa-tickets.ps1` and `_shared/postmark.ps1`) and `pwsh -NoProfile -File src/test.ps1`. Never edit the `.yml` by hand.

The ticket list and time entry calls come from `_shared/psa-tickets.ps1`, and the email from `_shared/postmark.ps1`. The PSA calls that haven't been proven by a live run are marked `Unverified` there.

### Proven live

**Proven on a HaloPSA sandbox (2026-12-21):** listing one demo client's tickets closed on a day (`closed_only` with `datesearch=datecleared`, counted in `America/New_York`), reading their time entries, flagging a ticket closed with no time, and emailing the report through Postmark. A ticket only counts when HaloPSA really closed it: on that tenant the agent screen's own Close outcome sets a status HaloPSA doesn't treat as closed (no close date), so those tickets aren't listed.
