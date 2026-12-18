# Run Portal Admin Tasks by Asking

Set up new client companies and run your clients' portals by asking in plain English. When you ask for a change, it shows you exactly what will change and waits for your approval first.

## See it in action

![Set Up a New Company adds a menu tile to a demo client, skipping the domain and user it already has](media/demo.gif)

| Six plain steps, no AI | A new client set up in one run | Adding to a client you already have |
|---|---|---|
| ![The Set Up a New Company workflow: Read the setup, Check for duplicates, Create the company, Add users and tokens, Add request forms and menu tiles, Summarize](media/01-workflow.png) | ![Run result: a demo company, its domain, a user, a token, a request form and a menu tile created](media/02-new-company.png) | ![Run result with company_id: the domain and user were skipped because the company already has them, and one menu tile was created](media/03-add-to-existing.png) |

## What happens

This is the **CloudRadial UCP Assistant**, an AI agent in AutomationAI for setting up and running your CloudRadial portal. Your team asks it questions in the **AI Playground**, and other automations run it behind the scenes. Your clients only notice once an approved change shows up in their portal.

Things you can ask it to do:

- **Set up a new client.** "Set up Contoso Ltd with the domain contoso.com and add Pat Lee as a user." It checks the company isn't already there, then adds the company, its domain, its company group, its first users, its tokens, starter request forms and menu tiles. The **Set Up a New Company** workflow in this folder does the same from a short form, in plain PowerShell steps with no AI.
- **Look up and audit.** "Which companies have no account manager?" Companies, users, services, tokens, articles, request forms and menus.
- **Report.** "How many users does each company have?" Counts and totals across your companies, in plain language.
- **Make changes, when you ask.** Create or update companies, users, services, tokens, articles, request forms and menus.

Devices, warranties, assessments, flexible assets, feedback and training courses are handled by its sibling, [Report on Devices, Compliance and Training by Asking](https://github.com/cloudradial/Automations/tree/main/cloudradial-ucp-reporting).

## What it protects

- **Every change needs your approval.** It says exactly what will change before it makes any create, update or delete.
- **No duplicates.** It looks for the company and its domain before setting up a new client, and stops if either is already there.
- **No guessing.** It finds each company, user or form by name first. If more than one matches, it asks which one you mean.
- **Preview by default.** Out of the box the agent describes changes but doesn't make them, and Set Up a New Company only lists what it would create until you send `"confirm": true`.

## Works with

CloudRadial: companies, users, domains, company groups, services, tokens, articles, request forms and menus. No PSA is needed.

- **Logo, theme, messaging, integrations and security roles:** CloudRadial only lets you set these in the portal, so it lists them as steps for you to finish.
- **Menu tiles:** it can't choose who sees a new tile yet, so it reminds you to show each one to Everyone.

## What you need

- AutomationAI
- For the agent: these CloudRadial extensions, installed and connected in AutomationAI: companies, tokens, services and content
- For Set Up a New Company: the CloudRadial API keys in your runner's Key Vault (`CloudRadial-BaseUrl`, `CloudRadial-PublicKey`, `CloudRadial-PrivateKey`). It doesn't use the agent or any extension.

## Set it up

1. **Download** the [agent and workflow files](https://github.com/cloudradial/Automations/releases/tag/cloudradial-ucp/v2.1.0).
2. To ask it things in the **AI Playground**, go to **Agents > Custom > Import** and upload the agent file. Importing it again later replaces the one you have.
3. Go to **Workflows > Import** and upload `set-up-new-company.yml`.
4. Open the **Check for duplicates**, **Create the company**, **Add users and tokens** and **Add request forms and menu tiles** steps. Under **Company**, pick the company whose runner keys should be used, then save. Publish and deploy the workflow.
5. To set up a client, open **Set Up a New Company**, choose **Run**, and fill in the company name plus anything else you have.

**Test it.** Run **Set Up a New Company** for a made-up company without `confirm`, and check the list of records it says it would create. Then run it again with `"confirm": true`.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/cloudradial-ucp#technical-details) cover the extensions it uses, the run input, how preview mode works, and what changed in 3.0.

---

## Technical details

**Formerly:** CloudRadial UCP Assistant | **Marketplace ID:** AAI-00031 | **Type:** Agent + workflow (PowerShell, no AI) | **Version:** 3.0.0

## Files

Each version is published as a release, with this automation's `.yml` files attached. Download them from the [**release**](https://github.com/cloudradial/Automations/releases/tag/cloudradial-ucp/v2.1.0).

| What | Link |
|---|---|
| View `cloudradial-ucp.agent.yml` (agent 0.2.2) | [GitHub](https://github.com/cloudradial/Automations/blob/main/cloudradial-ucp/cloudradial-ucp.agent.yml) |
| View `set-up-new-company.yml` (workflow) | [GitHub](https://github.com/cloudradial/Automations/blob/main/cloudradial-ucp/set-up-new-company.yml) |
| Download both | [Release](https://github.com/cloudradial/Automations/releases/tag/cloudradial-ucp/v2.1.0) |
| Sibling agent | [CloudRadial UCP Reporting](https://github.com/cloudradial/Automations/tree/main/cloudradial-ucp-reporting) |
| Related, no AI | [Add Many Client Companies at Once](https://github.com/cloudradial/Automations/tree/main/add-companies-to-portal) |
| Related, no AI | [Add Many KB Articles at Once](https://github.com/cloudradial/Automations/tree/main/bulk-create-kb-articles) |
| Related, no AI | [Load Your Request Forms into Any Portal](https://github.com/cloudradial/Automations/tree/main/import-service-catalog) |
| Related, no AI | [Onboard Many Portal Users at Once](https://github.com/cloudradial/Automations/tree/main/onboard-users-to-portal) |
| All files in this automation | [cloudradial-ucp](https://github.com/cloudradial/Automations/tree/main/cloudradial-ucp) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/cloudradial-ucp) |
| Marketplace listing | [AAI-00031](https://automations.cloudradial.com/marketplace/AAI-00031) |

## How it works

A general-purpose CloudRadial **AutomationAI agent** (slug `cloudradial-ucp-assistant`), the platform-native version of the **CloudRadial UCP MCP plugin** for portal setup and administration. It reasons over the CloudRadial extension tools to look up, audit, report on and (with approval) change companies, users, domains, company groups, services, tokens and portal content.

**Extensions** (88 tools): `cloudradial-v2-companies` (companies, users, domains, company groups), `cloudradial-v2-tokens`, `cloudradial-v2-services` and `cloudradial-v2-content` (articles, request forms and questions, menus, quickstarts, media). They use the runner secrets `CloudRadial-BaseUrl`, `CloudRadial-PublicKey` and `CloudRadial-PrivateKey`.

### Why two agents

All eight CloudRadial extensions together have 163 tools, and AutomationAI on OpenAI rejects a run with more than 128. So the plugin's reach is split across two agents:

| Agent | Extensions | Tools |
|---|---|---|
| **CloudRadial UCP Assistant** (this one): portal setup and admin | companies, tokens, services, content | 88 |
| [**CloudRadial UCP Reporting**](https://github.com/cloudradial/Automations/tree/main/cloudradial-ucp-reporting): devices, compliance, feedback, training | companies, endpoints, compliance, feedback, training | 103 |

A workflow's Agent node can narrow the tools further with `allowedExtensions`.

### Plugin features not in either agent

These plugin tools have no extension equivalent: `company_overview` and `count_resources` (the agents build the same answer from list calls), `endpoint_update_warranty`, the spreadsheet upload in `assessment_import`, and `raw_api_call`.

## Set Up a New Company (workflow)

`Start → Read the setup → Check for duplicates → Create the company → Add users and tokens → Add request forms and menu tiles → Summarize → End`

Every step is PowerShell calling the CloudRadial API with the runner's keys. There is no Agent node and no AI. Each step does a few calls and hands the plan on as JSON, so no step comes near a time or turn limit. (In 2.1 one Agent step did all of it, and it could stop at its 25-turn limit before creating anything.)

**Read the setup** checks the run input before anything is read or created. It stops the run, and names every problem at once, if the company name is missing, an email or domain is malformed, or a list is over the per-run limit.

**Run input** (`companyName`, or `company_id` for a company that already exists):

| Field | What it is | Limit |
|---|---|---|
| `companyName` | The new company's name | required for a new company |
| `company_id` (or `companyId`) | An existing CloudRadial company to add everything else to, for example one [New Client Onboarding](https://github.com/cloudradial/Automations/tree/main/new-client-onboarding) just created. The company itself is never created or changed, so the company fields below can't be sent with it. | |
| `domain` | Its default email domain, such as `contoso.com` | |
| `companyGroup` | An existing company group to add it to | |
| `accountManager`, `territory`, `psaIdentifier`, `psaKey` | Company fields, set only when given, and only for a new company | |
| `users` | `[{"firstName","lastName","email"}]` | 5 |
| `tokens` | `[{"token","value"}]` or `{"SupportPhone":"555-0100"}` | 5 |
| `requestForms` | `[{"subject","category","description"}]` | 3 |
| `menuTiles` | `[{"name","url","category"}]` | 3 |
| `confirm` | `true` creates the records. Left out or `false`, the run only lists what it would create. | |

The limits keep one run small. Add more users or forms afterwards with [Onboard Many Portal Users at Once](https://github.com/cloudradial/Automations/tree/main/onboard-users-to-portal) and [Load Your Request Forms into Any Portal](https://github.com/cloudradial/Automations/tree/main/import-service-catalog).

**Check for duplicates** only reads. It stops the whole setup, before anything is created, when a company with that name already exists (and names its id, so you can run again with `company_id`), when another company already has the domain, or when `company_id` isn't found. It skips, with the reason, a domain or group membership the company already has, a company group that doesn't exist (create it in the portal first), a user whose email is already in the portal, and, for an existing company, a token, request form or menu tile it already has.

**Create the company** creates the company with only the fields given, then reads it back by name for its id. It then adds the default domain and the group membership. If the company create fails, the later steps don't attempt anything.

**Add users and tokens** and **Add request forms and menu tiles** create the rest on that company, one record at a time. One failure is recorded and the others carry on. Users are never partner admins. Request forms are requests sent to the PSA (`isSendToPsa` true, self approval off, button text REQUEST) and shown to Everyone. Menu tiles get order 0 and edit rights 0, and are shown to Everyone.

**Summarize** returns `status` (`preview`, `done`, `partial` or `stopped`), `companyId`, a one-line `summary`, one line per record in `records` (created, would create, skipped and why, failed and the error, or not attempted), the counts, and `manualSteps`: logo and theme, messaging, the PSA and Microsoft 365 links, security roles, and inviting the users. The run fails only when every create failed.

**Compared with [New Client Onboarding](https://github.com/cloudradial/Automations/tree/main/new-client-onboarding):** that is a no-AI workflow that creates the company, domain and group membership, opens the onboarding checklist ticket in your PSA and writes a Microsoft 365 baseline report. Use it for your standard onboarding. Use this one when you also want users, tokens, request forms and menu tiles. To do both, run New Client Onboarding first, then this one with its `company_id`.

**Source:** each step is a script in [`src/`](https://github.com/cloudradial/Automations/tree/main/cloudradial-ucp/src) (`read-setup.ps1`, `check-duplicates.ps1`, `create-company.ps1`, `add-people.ps1`, `add-content.ps1`, `summarize.ps1`, with `connect.ps1` shared by the API steps). [`src/build.js`](https://github.com/cloudradial/Automations/blob/main/cloudradial-ucp/src/build.js) builds `set-up-new-company.yml` from them (`node src/build.js`, or `--check`). Edit those, never the `.yml`. [`src/test.ps1`](https://github.com/cloudradial/Automations/blob/main/cloudradial-ucp/src/test.ps1) runs the steps in strict mode, including whole runs against a fake CloudRadial API.

### Tested

- **Live, 2026-12-18 (media run, demo client):** a preview run for "Harborview Florist (Demo Co.)" listed 6 records and changed nothing. With `"confirm": true` it created the company, its default domain, one user, the `@SupportPhone` token, one request form and one menu tile, each checked afterwards through the API (the tile shows to Everyone). A second run with that `company_id` skipped the domain and user it already had and added one menu tile.
- **Before 3.0 (2.1, Agent step):** the same new-company run stopped at the agent's 25-turn limit without creating anything, which is why 3.0 splits it into PowerShell steps.

## Dry run and going live

This section is about the agent. Set Up a New Company has its own `confirm` input and doesn't use the agent.

`cloudradial-ucp.agent.yml` ships with `dryRunDefault: true`. In dry run the agent does all its reads and describes each change it *would* make, but changes nothing. AutomationAI has **no dry-run switch** on the workflow's Agent node, the deployment, or the agent's page. The setting lives only in the agent file, so going live means re-importing it:

1. Open `cloudradial-ucp.agent.yml` and change `dryRunDefault: true` to `dryRunDefault: false`. Leave everything else the same.
2. On **Agents → Custom → Import**, upload the edited file. Import is keyed on the slug, so it replaces the installed agent in place.
3. To go back to preview, set it to `true` and re-import.

The change applies to every automation that uses this agent. Each of them keeps `autoApprove: false`, so even when the agent is live every create still waits in the **Inbox** until you approve it. Keep the repo copy on `true`, so a fresh install always starts in preview.

## What changed in 3.0

- **Set Up a New Company is PowerShell only.** Its Agent step is now four API steps plus a summary, so it no longer depends on the agent, its extensions or its turn limit. It previews until you send `"confirm": true` (before, the preview came from the agent's `dryRunDefault`), and each create no longer waits in the Inbox.
- **Menu tiles are shown to Everyone** when they are created, so that manual step is gone.
- **Source:** one script per step in `src/`, and `src/test.ps1` also runs whole setups against a fake API.
- **Agent 0.2.2:** only its description changed, since no workflow in this folder runs it now. The bulk workflows it used to power (companies, KB articles, request forms, users) are also PowerShell only.

## What changed in 2.1

- **Set Up a New Company takes `company_id`,** to add users, tokens, forms and tiles to a company that already exists, for example straight after New Client Onboarding. It never creates or changes that company.
- **Agent 0.2.1:** its setup rules cover an existing company.
- **Source in the repo:** `src/read-setup.ps1`, `src/build.js` and `src/test.ps1`.

## What changed in 2.0

- **Agent 0.2.0.** It now requires `cloudradial-v2-content`, and it no longer requires `cloudradial-v2-endpoints` or `cloudradial-v2-compliance`. Those moved to the new [CloudRadial UCP Reporting](https://github.com/cloudradial/Automations/tree/main/cloudradial-ucp-reporting) agent, with feedback and training.
- **Moved to the Reporting agent:** Walk Into Every Client Call Prepared (Portal Lookup), Remove a Flexible Asset Type You No Longer Use, Bring IT Glue Documentation into the Portal, and Add Many Training Courses at Once. Import the Reporting agent before updating them.
- **New:** the Set Up a New Company goal workflow, and step-by-step company setup rules in the agent's instructions.
- **Company updates:** `cr_patch_company` sends plain fields, while the CloudRadial API documents company PATCH as JSON Patch. The agent stops and reports a 400 rather than falling back to a full replace. This hasn't been checked on a live update yet.
