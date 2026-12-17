# See Every Client's Service Desk Numbers, and the Tickets Behind Them

This automation builds a service desk dashboard in each client's CloudRadial portal from your PSA's tickets: tickets created and closed by month, top issue types, top requesters and open tickets. Every number carries ticket numbers that open the ticket in your PSA, so you can check a figure against the tickets behind it without exporting anything. You choose the gauges with one list, and the next run adds or removes their widgets.

## See it in action

![The Service Desk Metrics dashboard for one client](media/dashboard.png)

Clicking a ticket number on the dashboard opens that ticket in the PSA:

![Ticket #91783 opened in ConnectWise from the dashboard](media/connectwise-ticket.png)

## What your clients' dashboard shows

| Gauge | What it shows |
|---|---|
| `summary` | Open now, created this month, closed this month, median time to resolve |
| `volume` | Tickets created and closed per month (7 months by default), with the newest ticket numbers for each month |
| `types` | Top 6 issue types with count and share, and the newest ticket numbers for each |
| `requesters` | Top 6 requesters (the ticket's contact) with count and share, and their newest ticket numbers |
| `open` | The 8 newest open tickets with requester and age |

Issue types come from Autotask's **Issue Type** field, ConnectWise's ticket **Type**, and the ticket type in the other PSAs.

## What happens

1. You run it for one client, a list of clients or a whole CloudRadial company group, by hand or from a daily **Routine**.
2. It reads each client's tickets from your PSA for the months you choose.
3. The first run creates a **Service Desk Metrics** dashboard for the client and adds the gauges you picked.
4. Every run writes the numbers into the client's `@SD` tokens, which the gauges display.
5. Leave a gauge out of the `gauges` list and the next run removes its widget. Put it back and it returns in the first open space.

## What it protects

- **Read-only in the PSA.** It never changes a ticket.
- **Your edits stay.** Once a gauge is on the dashboard, the run never overwrites it, so colors, labels and layout you change in the portal are kept.
- **Previews first, if you want.** `"confirm": false` reads and counts without writing anything.
- **One client's data per dashboard.** Each client's tokens and tickets are their own.
- **Shared layouts stay shared.** A dashboard that comes from **Partner > Content** is never changed; only its numbers are refreshed.

## Works with

- **PSA:** ConnectWise PSA (tested live). Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk through the shared PSA library (not yet tested live).
- **Portal:** CloudRadial dashboards, Custom HTML widgets and company tokens.

## What you need

- AutomationAI, with CloudRadial API keys and your PSA's secrets on the runner
- Each client linked to its PSA company in CloudRadial, or the PSA company id sent in `psaCompanyMap`
- A **Routine** to refresh it (daily works well)

## Set it up

1. **Download** the workflow from the [release](https://github.com/cloudradial/Automations/releases/tag/service-desk-metrics/v1.0.0).
2. Go to **Workflows > Import**, upload `service-desk-metrics.yml`, then **Publish** and **Deploy** it.
3. Run it with **Test** for one client: `{"companyId": 1}`.
4. In the portal, open **Account > Dashboards > Service Desk Metrics** for that client and check that no `@SD` text shows.
5. Add a daily **Routine** with the same input, or `{"companyGroup": "<group name>"}` for every client in a company group.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/service-desk-metrics#technical-details) cover the run input, changing gauges and what was tested.

---

## Technical details

**Formerly:** Service Desk Metrics (built and tested in Nick's Test tenant) | **Marketplace ID:** Not listed yet | **Type:** Workflow (one PowerShell step, no AI) that builds its own dashboard | **Version:** 1.0.0

## Files

| What | Link |
|---|---|
| View `service-desk-metrics.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/service-desk-metrics/service-desk-metrics.yml) |
| Download | [Release](https://github.com/cloudradial/Automations/releases/tag/service-desk-metrics/v1.0.0) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/service-desk-metrics) |

## How it works

| Step | Type | What it does |
|---|---|---|
| Refresh the Service Desk Metrics dashboard | PowerShell (`_shared/psa.ps1`, `_shared/psa-tickets.ps1`, `_shared/cloudradial.ps1`) | Reads each company's tickets with `Find-PsaTickets` (created and closed in the window, plus open tickets), builds the gauge values and ticket links (`Get-PsaTicketUrl`), creates or updates the dashboard with `POST /v2/dashboard` and `POST`/`DELETE /v2/dashboard/{id}/widget`, and writes the `@SD` company tokens with `POST /v2/token`, skipping values that haven't changed. |

- The dashboard's id is kept in the company token `SDDashboardId`, so later runs update the same dashboard.
- Each gauge is found by its widget title. Renaming a gauge in the portal makes the next run add a fresh copy.
- Values live in tokens and the layout lives in the widgets: the portal shows HTML in a token value as plain text.
- ConnectWise ticket links include the `CW-CompanyID` login company, which ConnectWise needs to open the record. Set the optional `PSA-TicketUrlTemplate` secret (with `{id}`) to override the link format.
- Autotask requester names are looked up from the ticket's contact, and issue types from the `issueType` picklist.

## Run input

| Field | Required | Default | Meaning |
|---|---|---|---|
| `companyId` | One of these three | | One CloudRadial company. |
| `companyIds` | One of these three | | A list of CloudRadial companies. |
| `companyGroup` | One of these three | | A CloudRadial company group name; every company in it is refreshed. |
| `psaCompanyMap` | No | each company's PSA link | `{"<companyId>": <PSA company id>}`, when a company's PSA link is missing or wrong. |
| `psaCompanyId` | No | | The PSA company id when running one company. |
| `gauges` | No | all five | `["summary", "volume", "types", "requesters", "open"]` or the same as comma-separated text. A gauge left out is removed from the dashboard. |
| `months` | No | `7` | Months of history, 3 to 12. |
| `dashboard` | No | `Service Desk Metrics` | The dashboard's name. |
| `setup` | No | `true` | `false` refreshes only the numbers and never touches the dashboard's widgets. |
| `psa` | No | the `PSA-Type` secret | Which PSA to read. |
| `timeZone` | No | `America/New_York` | Time zone for month boundaries and the "updated" time. |
| `confirm` | No | `true` | `false` previews without writing. |

## Changing gauges

- **Remove one:** take its key out of `gauges` in the Routine's input and run it.
- **Add one back:** put the key back and run it; it lands in the first open space.
- **Change its look:** edit the widget's HTML in the portal (widget menu > **Settings**). Keep the `@SD` tokens and the widget title.
- **Share one layout:** build it on one client, **Save As** into a **Dashboards** content package, publish it to a company group in **Partner > Content**, and run with `"setup": false`.

## Tested

- Mocked strict-mode runs for ConnectWise and Autotask: gauge values, Autotask issue types and requester names, creating the dashboard, removing and re-adding a gauge, and the API's `{ data, success }` reply wrapper.
- Live in a test tenant on 2026-12-16 (ConnectWise, one client): the run built the dashboard with all five gauges (113 tickets created and 12 closed in 7 months, 1,418 open), later runs reused the same dashboard, leaving `requesters` out removed its widget, and putting it back placed it in the gap. A ticket number on the dashboard opened that ticket in ConnectWise.
- Not yet tested live: Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk; a company group run; a dashboard shared through **Partner > Content**.
