# Have Every Client's QBR Numbers Ready on One Planner Card

Before a quarterly business review, one run gathers a client's key numbers and puts them on a single internal Planner card in CloudRadial. Your vCIO walks into the meeting prepared, without pulling reports from four places.

## See it in action

**1. AutomationAI gathers the numbers and posts the card.**

![The workflow in the AutomationAI designer: Read inputs, Read CloudRadial data, Read PSA ticket trends, Read Microsoft 365 licences, then Post QBR-prep card](media/01-designer.png)

**2. The QBR prep card is on the client's Planner board.**

![The QBR prep: Q4 2026 card, opening with plain-sentence numbers about the demo client: 7 managed devices, 1 that is 5 or more years old, 1 due for replacement](media/02-qbr-prep-card.png)

**3. Further down, the card has the device tables.**

![Tables on the card: physical devices by age, warranty and operating system support](media/03-device-tables.png)

This was a live run for a demo client. Microsoft 365 licences were left out of this run.

## What happens

**One card per client, per quarter.** The card is called "QBR prep" with the quarter and year, and sits on that client's Planner board. It opens with plain sentences, then short tables:

- **Devices:** how many workstations, servers and virtual machines; how old they are; warranties expired or ending soon; operating systems that no longer get security updates; devices that haven't checked in for 30 days; and how many workstations are due for replacement.
- **Tickets:** tickets opened and closed this period compared with the period before, tickets open now, and the top 5 categories.
- **Training opportunities:** topics that keep coming up in tickets, such as Outlook, Excel or passwords, with example tickets, so you can suggest Academy courses that help users fix them themselves.
- **Microsoft 365 licences:** purchased, assigned and unassigned for each paid licence (optional).
- **Expiring items:** domains expiring within 60 days and certificates within 30 days.
- **Open recommendations:** the other open cards on the client's board, with their priority, summary and estimate, hardware refresh and warranty renewal cards first. They're the talking points for the review.

If something can't be read, the card says so in a sentence and the rest is still posted. Your clients don't see the card unless you choose to make it visible.

## What it protects

- **It changes nothing else.** It only reads CloudRadial, your PSA and Microsoft 365. Its one write is the Planner card.
- **No duplicates.** Running it again in the same quarter updates the same card, even if someone renamed it. Next quarter gets a new card.
- **One client's data stays on one card.** Every lookup is limited to that client. Licences are only included when the Microsoft 365 tenant is confirmed as that client's.
- **No AI.** The numbers come straight from your systems.

## Works with

ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk for ticket trends.

- **No PSA connected:** the ticket section says "not available" and the rest of the card is still posted.
- **Microsoft 365 not connected:** the licence section is skipped with a note.

## What you need

- AutomationAI, with CloudRadial connected
- Your PSA, connected in AutomationAI (optional, for ticket trends)
- The client's Microsoft 365, connected in AutomationAI with permission to read the organisation's details (optional, for licences)

## Set it up

**Once, in AutomationAI:**

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/releases/tag/qbr-data-pack/v1.1.0).
2. Go to **Workflows > Import** and upload it.
3. Click **Publish**, then **Deploy** to the runner that holds your connections.
4. If a client's Microsoft 365 connection is saved under that company in AutomationAI, open the workflow, set **Company** to that client on the **Read Microsoft 365 licences** step, then publish and deploy again. Do this after every import.

**Run it before each QBR.** Run it by hand and give it the client's CloudRadial company number. You can ask for a preview first, which shows the card text without posting it. You can also change how many days it looks back (90 by default).

**Schedule it (optional).** Go to **Routines** and attach a schedule, for example two weeks before each quarter's reviews. Save the client's company number on the runner so the Routine knows which client to prepare. Routines aren't part of the download, so add it after each import.

**Test it.** Run a preview for one client, then a real run, and check the client's Planner board for the "QBR prep" card.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/qbr-data-pack#technical-details) cover how each number is worked out, every setting and how to test it.

---

## Technical details

**Marketplace ID:** AAI-00065 | **Type:** Workflow (PowerShell, no AI, read-only except one internal Planner card) | **Version:** 1.1.0

Before a quarterly business review, one run gathers a client's device age and warranty picture, ticket trends from your PSA, Microsoft 365 licence usage, and expiring domains and certificates, and puts them on one internal CloudRadial Planner card for the vCIO. Nothing else is changed anywhere.

## Files

Each version is published as a release, with `qbr-data-pack.yml` attached. Download it from the [**release**](https://github.com/cloudradial/Automations/releases/tag/qbr-data-pack/v1.1.0).

| What | Link |
|---|---|
| Download `qbr-data-pack.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/qbr-data-pack/v1.1.0) |
| View the current source | [`qbr-data-pack.yml`](https://github.com/cloudradial/Automations/blob/main/qbr-data-pack/qbr-data-pack.yml) |
| Step sources, build script and test harness | [src/](https://github.com/cloudradial/Automations/tree/main/qbr-data-pack/src) |
| All files in this automation | [qbr-data-pack](https://github.com/cloudradial/Automations/tree/main/qbr-data-pack) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/qbr-data-pack) |

## How it works

A per-company AutomationAI workflow with five PowerShell steps and no AI, so it has no turn limit and works with any AI provider. It reads from CloudRadial, your PSA and (optionally) Microsoft 365, and writes one card. It never chains other automations, so nothing that can write runs as a side effect.

`Start → Read inputs → Read CloudRadial data → Read PSA ticket trends → Read Microsoft 365 licences → Post QBR-prep card → End`

1. **Read inputs** reads `company_id`, `quarter_days`, `preview`, `psa`, `psa_company_id` and `training_min_tickets`. A Routine sends no input, so every field has a default.
2. **Read CloudRadial data** finds the company, then reads only that company's records:
   - **Devices:** the count of workstations, servers and virtual machines; physical devices by age (under 3, 3 to 5, 5 to 7, 7 or more years, unknown); warranty expired, ending within 90 days, active or unknown; operating systems that no longer get security updates; devices that haven't checked in for 30 days; and how many workstations are due for replacement. Age, warranty, operating system support and "due for replacement" use the same rules as [Endpoint LifeCycle Manager](../endpoint-lifecycle-manager/) (age from the manufacture date, else the BIOS or processor date, shown as estimated).
   - **Planner:** the other open cards on the company's board (Completed, Declined and Archived are left out, and so is the QBR card itself), each with its subject, summary, priority and estimate. The estimate is the card's one-off price times units, and its monthly price times units. Endpoint LifeCycle Manager (`Endpoint Hardware Refresh - ...`) and warranty renewal (`Endpoint Warranty Renewal`) cards come first, then the rest by priority.
   - **Domains** that have expired or expire within 60 days, and **certificates** that have expired or expire within 30 days.
3. **Read PSA ticket trends** counts this client's tickets opened and closed in the last `quarter_days` days and in the same span before it, the tickets open now, and the top 5 categories of the tickets opened this period. It works with ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk, using GET calls only.
   - **Training opportunities.** Each ticket opened this period is checked, by its category and its subject, against eight topics: Outlook and email, Excel, Word, PowerPoint, Teams, OneDrive and SharePoint, passwords and sign-in, and phishing and suspicious email. A ticket can count towards more than one. A topic with at least `training_min_tickets` tickets (3 by default) is listed with its count and up to 3 example subjects. The subject comes from `summary` (ConnectWise, HaloPSA), `title` (Autotask), `Title` (Kaseya BMS) or `subject` (Zendesk, Syncro), from the same tickets the top categories are counted from.
   - The client is found in the PSA by `psa_company_id`, then by the PSA link on the CloudRadial company, then by an exact name match. If none matches, or no PSA is set up, this section says "not available" and the run carries on.
   - "Category" is the ticket type (ConnectWise, Zendesk), issue type (Autotask, Kaseya BMS, Syncro) or category (HaloPSA).
4. **Read Microsoft 365 licences** (optional) reads the tenant's subscriptions and shows licences purchased, assigned and unassigned per paid SKU. Free and trial SKUs are left out. It is skipped with a note on the card when the runner has no Microsoft 365 secrets, when the app lacks `Organization.Read.All`, or when the tenant can't be confirmed as this client's (see below).
5. **Post QBR-prep card** writes one CloudRadial Planner card on the company's board with the subject **QBR prep: Q4 2026** (the quarter the run falls in) and the stable key `qbr-data-pack:2026-Q4`.
   - A second run in the same quarter updates that card instead of adding another, even if someone renamed it. Next quarter's run makes a new card and leaves this one alone.
   - The card opens with plain sentences (devices, tickets, training opportunities, licences, expiring items, other open cards), then compact tables, including **Training opportunities** and **Open recommendations on this Planner board**. The summary line names up to 3 training topics. Anything that couldn't be read is said in a sentence instead of a table.
   - It is created internal only (not client visible), open, medium priority. If you make it visible, later updates leave that setting alone.

### Which company the card goes to

1. The run's `company_id` input.
2. Otherwise the `CloudRadial-CompanyId` secret on the runner.

With neither, the run stops with a plain message and writes nothing.

### Keeping one client's data on one card

- Every CloudRadial list is filtered to the company, and filtered again in the step.
- Every PSA call is filtered to the client's PSA company id.
- Microsoft 365 licences are only included when the tenant on the runner is confirmed as this client's: the tenant id on the CloudRadial company matches, or one of the tenant's verified domains is one of the company's domains in CloudRadial. When the company has no domains in CloudRadial, the tenant is trusted only if the company came from the runner's `CloudRadial-CompanyId` secret. Otherwise the licence section is left out with a note.

### Output

`status` (`success`, `pending_confirmation` for a preview, `rejected` for bad input, `error`), `message` (a plain sentence), `internal_note`, `actions`, `warnings`, `companyId`, `companyName`, `quarterLabel`, `cardAction` (`created`, `updated`, `would-create`, `would-update`), `productId`, `cardSubject`, `cardBody`, and the gathered sections: `devices`, `tickets`, `licences`, `domains`, `certificates` and `planner`.

## Download & import

**Download the workflow:** [`qbr-data-pack.yml`](https://github.com/cloudradial/Automations/releases/tag/qbr-data-pack/v1.1.0)

Then in AutomationAI: **Workflows → Import**, upload the `.yml`, add the [required runner secrets](#required-runner-key-vault-secrets), then **Publish** and **Deploy** it to the runner that holds them. To prepare every QBR automatically, attach a Routine (see [Import & test](#import--test)). A Routine isn't part of the export, so it has to be added after every fresh import.

## Required runner Key Vault secrets

| Secret | What it is |
|---|---|
| `CloudRadial-BaseUrl` | Your CloudRadial API base URL |
| `CloudRadial-PublicKey` | CloudRadial API public key |
| `CloudRadial-PrivateKey` | CloudRadial API private key |
| `CloudRadial-CompanyId` | Optional. The CloudRadial company number this runner belongs to, so a Routine knows which company to prepare |
| `PSA-Type` | Optional. `connectwise`, `autotask`, `halopsa`, `kaseyabms`, `syncro` or `zendesk`. Without it (and without `CW-ApiUrl`), ticket trends are left out |
| That PSA's own secrets | The same names as its catalog extension: `CW-ApiUrl`, `CW-CompanyID`, `CW-PublicKey`, `CW-PrivateKey`, `CW-ClientId`; or `Autotask-ApiUrl`, `Autotask-ApiIntegrationCode`, `Autotask-Username`, `Autotask-Secret`; or `Halo-ApiUrl`, `Halo-ClientId`, `Halo-ClientSecret`; or `KaseyaBMS-ApiUrl`, `KaseyaBMS-Username`, `KaseyaBMS-Password`, `KaseyaBMS-CompanyName`; or `Syncro-ApiUrl`, `Syncro-ApiKey`; or `Zendesk-BaseUrl`, `Zendesk-Email`, `Zendesk-ApiToken` |
| `M365-TenantId` | Optional. The client's Microsoft 365 tenant id (`Entra-TenantID` and `Graph-TenantId` also work) |
| `M365-ClientId` | Optional. The app registration's client id (`Entra-ClientID` and `Graph-ClientId` also work) |
| `M365-ClientSecret` | Optional. The app registration's client secret (`Entra-ClientSecret` and `Graph-ClientSecret` also work) |

### Microsoft 365 secrets stored per company

Sometimes a client's Microsoft 365 secrets (`M365-TenantID`, `M365-ClientID` and `M365-ClientSecret`) are saved under the company in AutomationAI (**Companies**, policy *Require company*) instead of in the runner vault. In that case, open the workflow in the designer and set **Company** to that client on the step: **Read Microsoft 365 licences**. Then publish and deploy.

- **Set it again after every import.** Importing a workflow clears the step Company setting, because the `.yml` doesn't carry it.
- **Without it,** the step uses the runner's shared secrets, so they sign in to the wrong tenant or fail.

## Required Graph permissions

Only needed for the optional licence section. Add this application permission to the Microsoft 365 app registration you already use (the one in the `M365-*` secrets), then grant admin consent. They add to what the app already has, so leave its existing permissions in place.

| Permission | Why | If it's missing |
|---|---|---|
| `Organization.Read.All` (or `Directory.Read.All`) | The tenant's verified domains (to confirm it's this client's) and its subscriptions | The licence section is left out, and the card says which permission to grant. The rest of the card is still posted. |

## Inputs

| Field | Default | What it does |
|---|---|---|
| `company_id` | none | The CloudRadial company number. When blank, the `CloudRadial-CompanyId` secret is used. |
| `quarter_days` | `90` | How many days the review covers (30 to 366). Tickets are compared with the same number of days before that. |
| `preview` | `false` | `true` gathers everything and returns the card text in `cardBody`, but writes nothing. |
| `psa` | none | Overrides the `PSA-Type` secret for this run. |
| `psa_company_id` | none | The PSA's own numeric id for this client, when CloudRadial's PSA link is missing or wrong. |
| `training_min_tickets` | `3` | How many tickets about one topic make it a training opportunity (1 to 100). |

**Why there's no `confirm` input:** this workflow never changes anything in CloudRadial, the PSA or Microsoft 365. Its only write is one internal Planner card, which is updated in place, and a Routine sends no input, so a `confirm` that defaults to `false` would stop a scheduled run from ever posting. Use `preview: true` to see the card first.

Example manual run: `{"company_id": 9, "quarter_days": 90, "preview": true}`

## Import & test

1. Import, add the secrets, then **Publish** and **Deploy** to the runner holding them.
2. **Preview.** Run it from **Test** with `{"company_id": <company number>, "preview": true}`. The run ends with `status: pending_confirmation`, `cardAction: would-create` (or `would-update`), the card text in `cardBody`, and no card written.
3. **Real run.** Run it again without `preview`. Check the company's CloudRadial Planner board for **QBR prep: Q<n> <year>**. Run it a second time and confirm the same card was updated (`cardAction: updated`), not duplicated.
4. **Check the numbers** against the company's endpoint list, the PSA's ticket list for that client, and the Microsoft 365 admin center's licence page.
5. **Schedule it (optional).** Attach a **Routine**, for example two weeks before each quarter's reviews. A Routine sends no input, so add the `CloudRadial-CompanyId` secret to the runner.

Strict-mode test harness (mocked Key Vault, CloudRadial, all six PSAs and Graph):

```
node qbr-data-pack/src/build.js --check
pwsh -NoProfile -File qbr-data-pack/src/test.ps1
```

### Calls not yet proven live

Each has an `Unverified` comment in `src/psa-tickets.ps1`. Check them on the first run against each PSA, then update `reference/build-kit/PSA.md`.

- **CloudRadial:** that `psaKey` on the company is the PSA's own company id for every PSA (it is used before a name match).
- **ConnectWise:** date conditions in square brackets on `dateEntered` and `closedDate`.
- **Autotask:** the `queryCount` field name, `completedDate` as the closed date, and `IncludeFields` (now with `title`) with `pageDetails.nextPageUrl` paging.
- **HaloPSA:** the `datesearch` values `dateoccurred` and `dateclosed`, `closed_only`, and `category_1` and `summary` on the ticket list.
- **Kaseya BMS:** `Title` on the ticket list (the subject used for training topics), `Filter.AccountIds`, `Filter.OpenDate*`, `Filter.CompletedDate*`, `Filter.ExcludeCompleted` and `TotalRecords`, taken from the public Swagger.
- **Syncro:** `customer_id`, `created_after` and `resolved_after` (from the Swagger); counts are worked out from the listed tickets, up to 1,000 per count.
- **Zendesk:** `organization:<id>` with `created>` and `solved>` times in a search count.

## Editing it

The five PowerShell steps are generated. Edit the files in `src/` (`inputs.ps1`, `cloudradial-data.ps1`, `psa-tickets.ps1`, `m365-licences.ps1`, `card.ps1`), then run `node qbr-data-pack/src/build.js`. It writes the `.yml` and pastes in the shared CloudRadial, PSA and Graph libraries from [`_shared`](../_shared/). Never edit the scripts inside the `.yml`.

**Optional AI summary.** The card is complete without AI. If you want a three-sentence executive summary, add an AI Prompt step between **Read Microsoft 365 licences** and **Post QBR-prep card** that reads the gathered numbers, and have it pass the input through with an added field. The card step would need a small change to print that field. This isn't shipped because the AI Prompt step's properties aren't documented yet.

## Tested

- **Live, 2026-12-18 (media run, demo client):** a real run for a demo client created one internal "QBR prep: Q4 2026" card (not client-visible) with the device, ticket, domain and certificate sections and the 19 other open cards. The runner's Microsoft 365 tenant wasn't the client's, so licences were left out with a note, as designed.
