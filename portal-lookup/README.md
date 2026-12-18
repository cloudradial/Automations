# Walk Into Every Client Call Prepared

Get a one-page briefing on any client in seconds: their users, devices, warranties and portal setup gaps. It only reads. Nothing is changed.

## See it in action

![A technician names a demo client and gets a briefing of its users, devices, warranties and setup gaps](media/demo.gif)

| Four plain steps, no AI | The briefing |
|---|---|
| ![The workflow: Run inputs, Find the company, Read users and devices, Write the briefing](media/01-workflow.png) | ![Briefing for a demo client: 15 portal users, 7 devices, no warranty dates on file, no account manager or portal logo](media/02-briefing.png) |

## What happens

Before a client call, a technician runs it in AutomationAI and names the company. It returns a briefing that starts with a short summary you could read aloud, then covers:

- **Company:** account manager, PSA link, portal logo and email domains
- **Users:** how many, and how many are linked to a PSA contact
- **Devices:** how many workstations and servers, how many warranties have expired, how many expire soon, and how many have no warranty date
- **Health:** devices that haven't checked in for 30 days or more, or are missing a warranty date or operating system

Setup gaps, such as no account manager, no logo, no email domain or no users, are listed in the summary.

Leave the company out and you get a portal-wide snapshot instead: the total number of companies and devices, then the companies that stand out (most devices, most expired warranties, no devices yet).

## What it protects

- **Read-only.** It only makes read calls to CloudRadial. There is no step that could change anything.
- **No guessing.** If the company name matches more than one company, it lists them instead of picking one.

## Works with

CloudRadial only. No PSA is needed.

## What you need

- AutomationAI
- The CloudRadial API keys in your runner's Key Vault: `CloudRadial-BaseUrl`, `CloudRadial-PublicKey` and `CloudRadial-PrivateKey`

## Set it up

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/releases/tag/portal-lookup/v1.1.0).
2. Go to **Workflows > Import** and upload it.
3. Open the **Find the company** and **Read users and devices** steps. Under **Company**, pick the company whose runner keys should be used, then save.
4. Click **Publish**, then **Deploy**.
5. Run it from **Test** or the **Run** dialog. Name a company, or leave it empty for the portal-wide snapshot.

**Optional:** change how far ahead a warranty counts as "expiring soon" (90 days by default). To have the briefing sent somewhere instead of reading it in AutomationAI, add the [Deliver Result](https://github.com/cloudradial/Automations/tree/main/deliver-result) step after it.

**Test it.** Run it for one of your clients and check the user and device counts match what you see in the portal.

## Need more detail?

See the [technical details](https://github.com/cloudradial/Automations/tree/main/portal-lookup#technical-details) for the inputs and how the workflow is built.

---

## Technical details

**Formerly:** Portal Lookup | **Marketplace ID:** AAI-00014 | **Type:** Workflow (PowerShell, no AI) | **Version:** 2.0.0

## Files

Each version is published as a release, with this automation's `.yml` file attached. Download it from the [**release**](https://github.com/cloudradial/Automations/releases/tag/portal-lookup/v1.1.0).

| What | Link |
|---|---|
| View `portal-lookup.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/portal-lookup/portal-lookup.yml) |
| Download `portal-lookup.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/portal-lookup/v1.1.0) |
| All files in this automation | [portal-lookup](https://github.com/cloudradial/Automations/tree/main/portal-lookup) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/portal-lookup) |
| Marketplace listing | [AAI-00014](https://automations.cloudradial.com/marketplace/AAI-00014) |

## How it works

`Start → Run inputs → Find the company → Read users and devices → Write the briefing → End`

Every step is PowerShell calling the CloudRadial API with the runner's keys, using GET calls only. There is no Agent node and no AI.

| Step | What it does |
|---|---|
| **Run inputs** | Checks the inputs below and fills in the defaults. A bad company id or window stops the run. |
| **Find the company** | Reads the company list. Matches the name exactly (any case) first, then names that contain it. More than one match: lists up to 10 and stops. Then reads the company's settings for the account manager, PSA link and logo. If those can't be read, the briefing says so and carries on. |
| **Read users and devices** | One company: its users, domains and devices. Portal-wide: every company's device count and every device's warranty date. |
| **Write the briefing** | Writes `summary` (the paragraph to read aloud) and `briefing` (the full text, in sections). |

A device's last check-in is the latest of its check-in, sync and full check-in times. A device with none of those counts as never checked in.

## Inputs

All optional.

| Field | Default | What it does |
|---|---|---|
| `companyName` | (none) | Brief on one company by name. |
| `cloudradialCompanyId` (or `company_id`) | (none) | Brief on one company by CloudRadial companyId. |
| `warrantyWindowDays` | `90` | Days ahead (1 to 1095) that count a warranty as "expiring soon". |

Example: `{"companyName": "Contoso Ltd"}`

## Output

`status` (`ok` or `not_found`), `summary`, `briefing`, and `companyId` for one company. When the name matched several companies or none, `summary` says so and `candidates` lists the matches.

## Tested

- **Live, 2026-12-18 (media run, demo client):** a run for "Meridian Consulting" matched the demo client by name and reported 15 portal users (10 linked to the PSA), 7 devices (1 server), no warranty dates on file and no account manager or logo, matching the portal. The first run reported the PSA link as missing, because the runner returns the company settings wrapped in `data`. That is fixed, and the second run read the PSA link correctly.
- **Offline:** whole runs against a fake CloudRadial API cover a match by name in any case, a match by id, a shorter warranty window, an ambiguous name, no match, the portal-wide snapshot, unreadable company settings and bad inputs.

## What changed in 2.0

- **PowerShell only, no AI.** 1.x ran the CloudRadial UCP Reporting agent with a read-only goal. AutomationAI no longer offers **Agents > Custom > Import**, so that agent couldn't be installed. 2.0 makes the same briefing from four PowerShell steps and needs no agent or extension.
- **Read-only by design:** the workflow only makes GET calls. Before, it relied on the agent's instructions and the Inbox approval.
- **More in the briefing:** email domains, users linked to the PSA, servers and virtual machines, devices with no warranty date, and when devices last checked in.
- **Not in 2.0:** the user role breakdown. Roles aren't on the user records the API lists.
