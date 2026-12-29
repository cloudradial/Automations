# Show Every Client's Patch Compliance in Their Planner

Each client gets a current patch compliance score and a plain list of the devices that need attention, right in their Planner. It's ready for your next review meeting, with no spreadsheet to build.

## See it in action

**1. Three script steps do the work: match each Datto site to a client, read the patch status, then write the cards.**

![The workflow in the AutomationAI designer: Start, Match sites to clients, Read patch status, Write Planner cards, then End](media/01-designer.png)

**2. Each client gets one Planner card, in plain sentences.** The computers here are made up.

![A Planner card called Patch Compliance Report: 63%, 7 of 11 computers have every approved update installed, followed by the computers that failed, are waiting, have no schedule or sent no information](media/02-planner-card.png)

## What happens

On a schedule you choose (weekly works well), the automation checks the patch status of every device in Datto RMM. For each client it works out a compliance score and writes one card in that client's Planner, called "Patch Compliance Report".

The card says, in plain sentences:

- the client's compliance score
- which devices failed to install patches
- which devices have patches on the way
- which devices have no patch policy at all (a setup gap to fix)
- which devices sent no patch information, so someone can check them

Each run updates the same card, so the Planner always shows the latest picture instead of piling up old cards. A client with several Datto sites gets one card that covers them all.

## What it protects

- **Fair scores.** Network devices, printers and ESXi hosts can't be patched, so they're left out of every score. Devices that sent no patch information are listed, never counted as failing.
- **No guessing which client is which.** If a Datto site can't be matched to a client, it's skipped and listed in the run results for you to sort out.
- **No half-finished scores.** If some of a client's devices can't be read, that client's card stays as it was and the run tells you.
- **Nothing is deleted or changed in Datto.** It only reads patch status and writes the one Planner card per client.
- **Your changes stay.** If your team changes a card's status, priority, category or visibility, later runs leave that alone.
- **A safe first run.** It starts in preview, so you can see what it would write before any card is created.

## Works with

- **Datto RMM:** the only RMM it reads patch status from.
- **Autotask:** if your Datto and Autotask integration is on, sites are matched to clients using the Autotask company. Otherwise it matches by company name.
- Datto's built-in Managed and OnDemand sites are left out unless you match them to a client yourself.

## What you need

- AutomationAI, with Datto RMM and CloudRadial connected
- Your clients set up as companies in CloudRadial

## Set it up

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/releases/tag/patch-compliance/v1.1.0).
2. Go to **Workflows > Import** and upload it.
3. Click **Publish**, then **Deploy**.
4. Run it once. It starts in preview, so nothing is written. Check the results list the right card for each client.
5. When you're happy, open the first step, change `$PreviewOnly = $true` to `$PreviewOnly = $false`, then publish and deploy again.
6. Schedule it as a weekly **Routine**.

New cards are hidden from your client's users at first. Make a card visible in the Planner when you're ready to share it.

**Optional settings.** If a site's name doesn't match its client in CloudRadial, add it to the site list at the top of the first step. You can also run it for a single client.

**Test it.** Run it twice, then open a client's Planner and check there's one "Patch Compliance Report" card, updated by the second run rather than duplicated.

**Upgrading from 1.0.0?** This version doesn't use the RMM Agent. Import it as a new workflow, copy any site matches from the agent's settings, then turn off the old workflow's Routine. It carries on updating the cards you already have.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/patch-compliance#technical-details) cover how devices are sorted, how sites are matched to clients, and what the run reports back.

---

## Technical details

**Formerly:** Patch Compliance | **Marketplace ID:** AAI-00035 | **Type:** Workflow | **Version:** 1.1.0

## Files

Each version is published as a release, with this automation's `.yml` file(s) attached. Download it from the [**release**](https://github.com/cloudradial/Automations/releases/tag/patch-compliance/v1.1.0).

**Import** [`patch-compliance.yml`](https://github.com/cloudradial/Automations/blob/main/patch-compliance/patch-compliance.yml) on **Workflows → Import**.

| What | Link |
|---|---|
| View `patch-compliance.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/patch-compliance/patch-compliance.yml) |
| Download `patch-compliance.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/patch-compliance/v1.1.0) |
| All files in this automation | [patch-compliance](https://github.com/cloudradial/Automations/tree/main/patch-compliance) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/patch-compliance) |

## How it works

Three PowerShell steps, with no AI in them. Version 1.0.0 gave the whole job to the shared RMM Agent, which could repeat the same look-ups until it hit AutomationAI's 25-turn limit and stopped before writing a card. Its instructions also left out fields that CloudRadial requires on a new card.

| Step | What it does | Writes |
|---|---|---|
| **Match sites to clients** | Lists the Datto sites and CloudRadial companies and pairs them. Holds the settings. | Nothing |
| **Read patch status** | Reads each matched client's devices and puts each one in a group. | Nothing |
| **Write Planner cards** | Finds each client's card, then updates it or creates it. | One card per client |

### Settings

At the top of the first step:

| Setting | Default | What it does |
|---|---|---|
| `$PreviewOnly` | `$true` | Lists the cards it would write. `$false` writes them. |
| `$SiteCompanyMap` | `'{}'` | JSON that puts a Datto site (name or uid) with a CloudRadial company id, for example `'{"Contoso HQ": 42}'`. It wins over every other match. |
| `$PlannerCategory` | `'Security'` | The category on new cards. |
| `$PlannerCategoryId` | `6` | That category's number: 1 Decision Making, 2 Collaboration, 3 Productivity, 4 Compliance, 5 Continuity, 6 Security, 7 Efficiency. The run stops if the name and number disagree. For a category of your own, use its own name and number. |

A run can also be sent `preview` (true or false), `siteCompanyMap`, and `siteUid` (a Datto site uid or name). `siteUid` limits the run to the client that site belongs to, and reads all of that client's sites, so the card is never based on part of a client.

### How sites are matched

In this order, stopping at the first match:

1. `siteMap`: your `$SiteCompanyMap`.
2. `psaId`: the site's Autotask company id equals the company's PSA key (or PSA identifier) in CloudRadial.
3. `name`: the names are the same once case, punctuation and Ltd, Inc, LLC or Group are ignored.

A site is left out, with the reason, when nothing matches, when more than one company matches, or when its Autotask id and its name point to different clients.

### How devices are grouped

| Group | Datto RMM patch status | In the score? |
|---|---|---|
| Compliant | `FullyPatched` | Yes |
| Pending | `ApprovedPending`, `RebootRequired` | Yes |
| Failing | `InstallError` | Yes |
| No policy | `NoPolicy` | Yes |
| No data | `NoData`, blank, or a status this workflow doesn't know (which adds a warning) | No |
| Not patchable | Any status, for network devices, printers and ESXi hosts | No |

Score = compliant ÷ (compliant + pending + failing + no policy), rounded down, so 100% always means every scored device. Deleted devices are ignored. A card names up to 25 devices in each group and counts the rest.

### What the run reports

`status` (`success` or `incomplete`), `message`, `cardsWritten`, `cardsPreviewed`, `fleet` (totals and score), `clients` (score, how it matched and what happened to the card), `failedClients`, `unmatchedSites`, `duplicateCards` and `warnings`. A preview also includes each card's text.

## Confirm in your tenant

- Runner secrets: `Datto-ApiUrl`, `Datto-ApiKey`, `Datto-ApiSecret`, `CloudRadial-BaseUrl`, `CloudRadial-PublicKey`, `CloudRadial-PrivateKey`. If they are saved on an AutomationAI company instead, choose that company on all three steps.
- Cards are found by their exact title. If someone renames a card, the next run creates a new one.
- If a client already has more than one "Patch Compliance Report" card, the newest is updated and the others are listed in `duplicateCards` for you to delete.

**Tested on 2026-12-29:** a preview read live Datto RMM devices and wrote nothing. A demo client with made-up devices got one card, and a second run updated it. Matching by Autotask company id has only been tested with made-up data.

## Changing it

Edit the `.ps1` files in [`src`](https://github.com/cloudradial/Automations/tree/main/patch-compliance/src), never the `.yml`. Then run `node patch-compliance/src/build.js` and `pwsh -NoProfile -File patch-compliance/src/test.ps1`.
