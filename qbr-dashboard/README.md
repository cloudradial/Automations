# Live QBR Dashboard

A Quarterly Business Review that's always up to date, right in your client's portal: ticket trends, projects, devices, security and an overall health score, filled from your PSA, Datto RMM, CloudRadial and Microsoft 365. QBR prep goes from hours of exporting to zero.

## See it in action

**1. AutomationAI refreshes the numbers.**

![The workflow in the AutomationAI designer, with one step: Refresh the QBR dashboard](media/01-designer.png)

**2. Your client opens their QBR in the portal.**

![The Quarterly Business Review dashboard: 17 tickets this quarter, 50% resolved in 3 days, 10 managed endpoints, a health score of 38, and tickets created and closed by month](media/02-overview-and-tickets.png)

**3. Further down, it covers projects, security and devices.**

![The Projects and the Security and Device Lifecycle widgets: patch compliance 50%, antivirus coverage 90%, 10 devices and an estimated refresh budget of $9,800](media/03-projects-and-security.png)

This was a live run for a demo client, with tickets from a HaloPSA sandbox and devices from a Datto RMM test account. Microsoft 365 wasn't connected, so MFA and Secure Score show a dash. The client had no open projects.

## What your clients see in the portal

A **Quarterly Business Review** dashboard with four widgets:

- **QBR Overview:** tickets this quarter, % resolved within 3 days, median resolve time, CSAT, managed devices, Microsoft Secure Score, and an overall health score with Service, Security, Lifecycle and Adoption sub-scores.
- **Ticket Volume:** tickets created vs closed for the last 6 months, plus the top ticket types.
- **Projects:** open PSA projects with progress, due date and status (ConnectWise PSA, Autotask and HaloPSA).
- **Security and Device Lifecycle:** MFA, patch, antivirus and check-in coverage, Secure Score, Windows 10 exposure, the device fleet by lifecycle stage and an estimated refresh budget.

## What happens behind the scenes

- **Your PSA:** ticket counts by month, resolve times, ticket types and open projects for the client. Works with ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk.
- **Datto RMM:** devices, patch and antivirus status, check-ins and operating systems.
- **CloudRadial:** CSAT from feedback, and portal or Signal adoption.
- **Microsoft 365:** Secure Score and MFA registration, when your app has the permissions.
- **Writes the @CH company tokens** the widgets display. Anything it can't read shows a dash, never a made-up number.

## Works with

ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro or Zendesk, plus Datto RMM and Microsoft 365.

## What you need

- AutomationAI, with your PSA, Datto RMM and CloudRadial connected
- Optional: your Microsoft 365 app with **SecurityEvents.Read.All** (Secure Score) and **AuditLog.Read.All** (MFA registration)
- A **Routine** to refresh it (daily works well)

## Set it up

**Once, in AutomationAI:**

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/releases/tag/qbr-dashboard/v1.1.0).
2. Go to **Workflows > Import** and upload it.
3. Click **Publish**, then **Deploy**.
4. Run it once with **Test** for your client (input below), then add a daily **Routine** with the same input.

```json
{"companyId": 1, "psaCompanyId": 250, "tenantId": "<client's Microsoft 365 tenant id>", "confirm": true}
```

**In your UCP portal, add the dashboard** for the client: **Account > Dashboards > Add Dashboard**, named **Quarterly Business Review**, then four **Custom HTML** widgets (2 wide by 3 high, in a 2x2 grid) with the HTML from [widgets/widgets.json](https://github.com/cloudradial/Automations/blob/main/qbr-dashboard/widgets/widgets.json). Or use `POST /v2/dashboard` and `POST /v2/dashboard/{id}/widget?companyId=`.

**Test it.** Reload the dashboard: no `@CH` text should show.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/qbr-dashboard#technical-details) cover the inputs, the scoring and the widgets.

---

## Technical details

**Marketplace ID:** AAI-00087 | **Type:** Workflow (one PowerShell step, no AI) plus a 4-widget dashboard | **Version:** 1.1.0

Built on the [Client Health](../client-health/) dashboard template, filled by a plain script instead of an agent.

## Files

| What | Link |
|---|---|
| View `qbr-dashboard.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/qbr-dashboard/qbr-dashboard.yml) |
| Download `qbr-dashboard.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/qbr-dashboard/v1.1.0) |
| Widget HTML and demo token values | [widgets/](https://github.com/cloudradial/Automations/tree/main/qbr-dashboard/widgets) |
| Step source, widget template builder, build script and tests | [src/](https://github.com/cloudradial/Automations/tree/main/qbr-dashboard/src) |

## Inputs

| Input | Default | What it does |
|---|---|---|
| `companyId` | required | The CloudRadial company whose tokens to write |
| `psa` | the `PSA-Type` secret | Which PSA to read: `connectwise`, `autotask`, `halopsa`, `kaseyabms`, `syncro` or `zendesk`. With no `PSA-Type` secret, ConnectWise when `CW-ApiUrl` is set |
| `psaCompanyId` | the company's PSA link, then an exact name match | The client's company id in your PSA |
| `tenantId` | the company's tenant id | Microsoft 365 tenant for Secure Score and MFA |
| `sites` | all sites | Datto RMM site names to include |
| `refreshCostPerDevice` | `1400` | Used for the estimated refresh budget |
| `timeZone` | `America/New_York` | Time zone for the reporting period and Updated date |
| `cloudradial_company` | none | Use that portal's `CloudRadial-*-<name>` runner secrets |
| `confirm` | `true` | `false` previews without writing tokens |

## Scoring

- **Service:** % of tickets closed in the last 90 days that were resolved within 3 days.
- **Security:** average of MFA, patch, antivirus and Secure Score (whichever are available).
- **Lifecycle:** % of devices that are current (not Windows 10, seen in the last 90 days).
- **Adoption:** % of the company's users active in the portal in 90 days, or Signal desktops signed in.
- **Overall:** the average of the four.

## Required runner Key Vault secrets

| Secret | Used for |
|---|---|
| `PSA-Type` plus your PSA's own secrets (`CW-*`, `Autotask-*`, `Halo-*`, `KaseyaBMS-*`, `Syncro-*` or `Zendesk-*`, the same names as its catalog extension) | Tickets and projects. A runner with only the `CW-*` secrets still works as ConnectWise |
| `Datto-ApiUrl`, `Datto-ApiKey`, `Datto-ApiSecret` | Devices |
| `M365-ClientId`, `M365-ClientSecret` | Optional. Secure Score and MFA |
| `CloudRadial-BaseUrl`, `CloudRadial-PublicKey`, `CloudRadial-PrivateKey` | Feedback, users and tokens |

## Notes

- The webhook ships disabled. Run it from a Routine or manually.
- **Version 1.1.0 (2026-12-11):** reads tickets and projects from any of the six supported PSAs through the shared PSA library, instead of ConnectWise only. Projects come from ConnectWise PSA, Autotask and HaloPSA; on Kaseya BMS, Syncro and Zendesk the Projects widget says projects aren't read. Zendesk resolve times use the newest 100 solved tickets (one metrics read each). The Autotask ticket read ran live on 2026-12-22 in a preview on a sandbox: 14 tickets, no warnings. The demo client had no open projects, so listing Autotask projects isn't proven. The HaloPSA ticket read ran live on a sandbox on 2026-12-23: 17 tickets, 134 tokens written and the dashboard shown in a demo client's portal. That client had no open projects either, so listing HaloPSA projects isn't proven. The ticket reads for Kaseya BMS, Syncro and Zendesk pass the offline tests but haven't been run against a live tenant yet.
- Tested live in the AutomationAI test tenant on 2026-11-19: 134 tokens written from ConnectWise, Datto RMM and Microsoft Secure Score. Build with `node src/build.js` (it pastes in `_shared/psa.ps1` and `_shared/psa-tickets.ps1`); test with `pwsh -NoProfile -File qbr-dashboard/src/test.ps1`.
