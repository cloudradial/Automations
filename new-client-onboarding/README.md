# Onboard a New Client in CloudRadial, the PSA and Microsoft 365

Bring on a new client in one run: create their CloudRadial company linked to the PSA, open an onboarding checklist ticket, and see the Microsoft 365 security baseline you'd apply before anything touches their tenant.

## What happens

Your team runs it by hand for each new client, with the client's name and email domain:

- **It checks first.** It makes sure the client isn't already in CloudRadial and finds them in your PSA.
- **It sets up the client in CloudRadial:** a new company linked to their PSA company, with their domain, and added to a company group if you name one.
- **It opens one onboarding ticket** in your PSA with a checklist, from the signed agreement and admin access through the RMM rollout and backups to the 30-day check-in. You can use your own checklist instead.
- **It previews a Microsoft 365 security baseline:** the standard security groups and sign-in policies you'd add, and which ones the client already has. It changes nothing in their tenant.
- **The baseline report goes into the client's admin-only Report Archives,** and an internal note on the ticket says what was set up.

## What it protects

- **Preview first.** The first run shows every change and makes none. Run it again to make them.
- **No duplicates.** A client who's already in CloudRadial is refused, and a rerun reuses the open onboarding ticket rather than opening another, even if it was renamed.
- **The right client.** It needs exactly one matching company in your PSA, and the Microsoft 365 tenant must own the client's domain, so one client is never reported under another.
- **Their tenant is never changed.** The security baseline is a preview, because a sign-in policy switched on too early can lock everyone out.

## Works with

CloudRadial, and ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro or Zendesk. Microsoft 365 is optional.

- **Proven live:** CloudRadial with HaloPSA. The other PSAs and the Microsoft 365 baseline haven't been run live yet, so try it on a test client first.
- **Some things stay in the portal:** linking the company to its Microsoft 365 tenant, the RMM agent and portal branding have no API. They're on the checklist.
- **For a form your clients or sales team fill in,** use [Onboard a New Client from One Form](https://github.com/cloudradial/Automations/tree/main/new-client-onboarding-form) instead.

## What you need

- AutomationAI, with your CloudRadial and PSA keys on the runner
- Optional: a Microsoft 365 app your clients consent to, for the baseline preview

## Set it up

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/releases/tag/new-client-onboarding/v1.0.1).
2. Go to **Workflows > Import** and upload it.
3. Click **Publish**, then **Deploy** to the runner that holds your CloudRadial and PSA keys. The [technical details](https://github.com/cloudradial/Automations/tree/main/new-client-onboarding#required-runner-key-vault-secrets) list exactly what it needs.
4. Run it from **Test** with the client's name and domain. Read the planned changes and the baseline.
5. Run it again with `"confirm": true` to create the company and open the ticket.

**Test it.** Use a test client that exists in your PSA, then check the new company, the ticket's checklist and the baseline report.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/new-client-onboarding#technical-details) cover every check, what the CloudRadial API can and can't set, the security baseline in full, and every run setting.

---

## Technical details

**Marketplace ID:** TBD | **Type:** Workflow (run by hand, MSP-wide) | **Version:** 1.0.1

## Files

Each version is published as a release, with this automation's `.yml` file attached. Download it from the [**release**](https://github.com/cloudradial/Automations/releases/tag/new-client-onboarding/v1.0.1).

| What | Link |
|---|---|
| View `new-client-onboarding.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/new-client-onboarding/new-client-onboarding.yml) |
| Download `new-client-onboarding.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/new-client-onboarding/v1.0.1) |
| Step source, build script and test harness | [src/](https://github.com/cloudradial/Automations/tree/main/new-client-onboarding/src) |
| All files in this automation | [new-client-onboarding](https://github.com/cloudradial/Automations/tree/main/new-client-onboarding) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/new-client-onboarding) |

## Which onboarding automation to use

| You want to | Use |
|---|---|
| Onboard **one new client** end to end: company, PSA link, domain, group, checklist ticket and the Microsoft 365 baseline | **This workflow** |
| Add **many companies at once** from a list, with nothing else | [Add Companies to the Portal](../add-companies-to-portal/) |
| Add **portal users** to a company from a list (when its Microsoft 365 or PSA sync isn't used) | [Onboard Users into the Portal](../onboard-users-to-portal/) |
| Set up a **prospect** in the portal before they sign, with recommended Planner cards and no PSA | [Set Up a Prospect in the Portal](../prospect-portal-setup/) (built from this folder's `src/`) |

They work together. If a company was already created with Add Companies to the Portal, run this workflow with `company_id` set to that company, and it skips the create and does the rest.

## How it works

Steps: **Read inputs > Check CloudRadial and the PSA > Microsoft 365 baseline preview > Create the company and open the ticket.** No AI step is used; the rules are fixed.

AutomationAI has no approval step, so the workflow **previews first**. With `confirm` false (the default) it reads everything, works out every change, and writes nothing anywhere. Run it again with `confirm` true to make the changes.

1. **Read inputs** checks the input. A missing or malformed `company_name` or `primary_domain` stops the run before any call.
2. **Check CloudRadial and the PSA** (read-only):
   - Stops with a plain sentence if the CloudRadial or PSA secrets are missing.
   - Rejects the run if the client is already in CloudRadial: a company with the same name, a company that already has `primary_domain`, or a company already linked to the same PSA company. The message gives the company number, so you can finish that company's onboarding with `company_id` instead.
   - Finds `company_group`, which must already exist (a typo never creates a stray group).
   - Finds the client's company in the PSA. With `psa_company_id` it uses that id. Otherwise it searches by `company_name` and needs **exactly one exact name match**; none or several stops the run and lists what it found.
3. **Microsoft 365 baseline preview** (read-only, every run). See [The Microsoft 365 baseline](#the-microsoft-365-baseline).
4. **Create the company and open the ticket.** On a confirm run it makes these changes in order and stops at the first failure, saying what ran and what didn't:
   1. Creates the CloudRadial company with its PSA link (or, with `company_id`, links that company to the PSA if it has no link yet).
   2. Adds `primary_domain` to the company as its default domain.
   3. Adds the company to `company_group`.
   4. Opens **one** onboarding checklist ticket for the client in the PSA (ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro or Zendesk). The checklist is in the ticket description. Skipped when `ticket_id` is given, or when the check step finds an open ticket for this PSA company with the summary `New client onboarding: <company_name>` (found with the shared `Find-PsaTickets`), or a renamed one; that ticket is used instead.

   It then writes the Microsoft 365 baseline into the company's **Onboarding** report archive (Compliance > Reports, admins only, never the knowledge base) and adds an **internal** note to the ticket with what was set up and the baseline. If either of those fails, the run still finishes, says so in `warnings`, and returns the report as `report_html`.

If a confirm run stops after creating the company, the message tells you to run again with `company_id` (and `ticket_id` if the ticket was opened), so nothing is created twice.

**Safe to retry.** A ServiceAI **Retry** (or a rerun with `company_id`) reuses the open onboarding ticket instead of opening a second one. The internal note goes through the shared `Add-PsaNote -Marker` and ends with `[new-client-onboarding: <ticket id> <note hash>]`, where the hash is the first 8 hex characters of the note's SHA-256. A rerun with the same outcome adds no second note; a rerun that finished more of the work adds its new note. The marker holds no name or domain. Every note is internal: the workflow writes no client-visible note (`public_note` is only returned in the output).

**Renamed tickets (1.0.1):** when no open ticket has that summary, the workflow checks the newest 100 open tickets of this PSA company for the description it wrote, then for a note that holds both its marker and the client's name. If some tickets couldn't be checked, `warnings` says so and a new ticket is opened. Version 1.0.0 only checked the summary, so a rerun opened a second ticket when a person, or a tool like ServiceAI, had renamed the first. This is proven live on HaloPSA (see [Proven live](#proven-live)).

### What the CloudRadial API can and can't set

| Set by this workflow | How |
|---|---|
| Company name, PSA link (`psaKey`, `psaIdentifier`), account manager, territory | `POST /v2/company` |
| Default domain | `POST /v2/domain` |
| Company group membership | `POST /v2/companygroupcompany` |

**Not settable through the API:** the company's Microsoft 365 tenant link, the RMM or data agent, and portal branding. **User and endpoint sync** is driven by the portal's integrations (Microsoft 365 or PSA contacts for users, the RMM or data agent for endpoints). The CloudRadial v2 API has **no sync call**, so this workflow can't start a sync. It reports what it can see instead: for an existing company, how many users and endpoints it has so far. The default checklist includes linking Microsoft 365 and installing the agent, so the ticket tracks the steps the API can't do.

PSA link values: `psaKey` is the PSA's company number. `psaIdentifier` is the ConnectWise company identifier when the company was found by name, and otherwise the PSA company number.

### The Microsoft 365 baseline

The workflow reads the client's tenant and reports what it **would** apply. It never creates a group or a policy in this version.

| Standard security group | Purpose |
|---|---|
| `SG-All Staff` | Every licensed staff member, for assigning apps, licences and policies to everyone |
| `SG-Admins` | People who hold admin roles |
| `SG-Break Glass Exclusion` | Two cloud-only emergency admin accounts, left out of every Conditional Access policy |

| Conditional Access policy (report-only mode) | What it does |
|---|---|
| `CA001 - Require MFA for admins` | MFA for Microsoft's 14 template admin roles, every app |
| `CA002 - Require MFA for all users` | MFA for every user, every app |
| `CA003 - Block legacy authentication` | Blocks Exchange ActiveSync and other legacy clients |

Every policy excludes `SG-Break Glass Exclusion`. For each group and policy the report says whether it already exists, is already covered by an existing policy (for example, a policy that already blocks legacy clients), or would be created. It also reads the security defaults setting and whether the tenant has Entra ID P1 (Conditional Access needs it), and lists the next steps. The full policy definitions are in the `m365.policies[].definition` output, ready for the next version.

**Which tenant:** the `tenant_id` input, or else the tenant that owns `primary_domain`. Either way, the tenant must list `primary_domain` as a verified domain, or the run is rejected, so one client's tenant is never reported under another client.

**Skipped, with a note in `warnings` and the ticket:** when `include_m365` is false, when the `M365-ClientId` and `M365-ClientSecret` secrets aren't set, or when the app can't sign in to the client's tenant (usually because the client hasn't consented to it yet). The CloudRadial and PSA parts still run.

**Why applying the baseline is the next version:** a Conditional Access policy that is switched on can lock everyone out of the tenant, including the MSP. Two break-glass accounts must exist, be stored safely and be in `SG-Break Glass Exclusion` before any policy is enforced, and the policies should sit in report-only mode while someone checks the sign-in logs. Security defaults also have to be turned off at the moment the policies are switched on. Those are judgment calls for a technician, so this version stops at the report.

## Download & import

**Download the workflow:** [`new-client-onboarding.yml`](https://github.com/cloudradial/Automations/blob/main/new-client-onboarding/new-client-onboarding.yml)

Then in AutomationAI: **Workflows > Import**, upload the `.yml`, add the [required runner secrets](#required-runner-key-vault-secrets), then publish and deploy it to the runner that holds your MSP-wide CloudRadial and PSA secrets. Full steps are under [Import & test](#import--test).

## Required runner Key Vault secrets

| Secret | Needed for |
|---|---|
| `CloudRadial-BaseUrl`, `CloudRadial-PublicKey`, `CloudRadial-PrivateKey` | Everything. The run stops with a sentence naming any that are missing. |
| `PSA-Type` plus that PSA's secrets (`CW-*`, `Autotask-*`, `Halo-*`, `KaseyaBMS-*`, `Syncro-*` or `Zendesk-*`) | Finding the PSA company, opening the ticket and adding the note. Same names as the PSA's catalog extension. Kaseya BMS also needs `KaseyaBMS-NoteTypeId` for the note, and may need its optional ticket ids (see [`_shared`](../_shared/)). |
| `M365-ClientId`, `M365-ClientSecret` (the `Entra-*` and `Graph-*` names work too) | Optional. A **multi-tenant** app registration that each client consents to (for example through your GDAP or CSP onboarding). Without them the Microsoft 365 baseline is skipped. `M365-TenantId` is not used: the tenant comes from `tenant_id` or `primary_domain`. |

### Microsoft 365 secrets stored per company

Sometimes a client's Microsoft 365 secrets (`M365-TenantID`, `M365-ClientID` and `M365-ClientSecret`) are saved under the company in AutomationAI (**Companies**, policy *Require company*) instead of in the runner vault. In that case, open the workflow in the designer and set **Company** to that client on the step: **Microsoft 365 baseline preview**. Then publish and deploy.

- **Set it again after every import.** Importing a workflow clears the step Company setting, because the `.yml` doesn't carry it.
- **Without it,** the step uses the runner's shared secrets, so they sign in to the wrong tenant or fail.

## Required Graph permissions

Add these application permissions to the multi-tenant Microsoft 365 app you already use (the one in the `M365-*` secrets), then grant admin consent in the client's tenant. All are read-only. They add to what the app already has, so leave its existing permissions in place.

| Permission | Why |
|---|---|
| `Organization.Read.All` | Checking the tenant owns `primary_domain`, and reading licences (Entra ID P1) |
| `Policy.Read.All` | Reading security defaults and Conditional Access policies |
| `Group.Read.All` | Reading existing security groups |

If a permission is missing, the run stops before changing anything, with a sentence naming it, for example: "Can't read the client's groups. The app registration needs the Group.Read.All application permission, with admin consent in the client's tenant (or set include_m365 to false). Nothing was changed."

## Inputs

| Input | Default | Meaning |
|---|---|---|
| `company_name` | required | The client's name, exactly as it should appear in CloudRadial |
| `primary_domain` | required | The client's main email domain, for example `contoso.com` |
| `psa_company_id` | empty | The client's company number in the PSA. When empty, the PSA is searched by `company_name` and exactly one exact match is needed. |
| `company_group` | empty | A CloudRadial company group to add the company to. It must already exist. |
| `account_manager`, `territory` | empty | Optional CloudRadial company fields |
| `company_id` | empty | An existing CloudRadial company to finish onboarding (made by Add Companies to the Portal, or by an earlier run that stopped). No company is created. |
| `ticket_id` | empty | An onboarding ticket that already exists. No new ticket is opened; the note goes on this one. When empty, an open `New client onboarding: <company_name>` ticket for the PSA company is reused if there is one. |
| `checklist` | the 10 items below | The ticket's checklist: a list, or text with one item per line (or separated by `;`). Up to 50 items. |
| `ticket_queue` | PSA default | Board (ConnectWise), queue (Autotask, Kaseya BMS id), team (HaloPSA), issue type (Syncro) or group id (Zendesk) |
| `tenant_id` | the tenant that owns `primary_domain` | The client's Microsoft 365 tenant id |
| `include_m365` | `true` | `false` skips the Microsoft 365 baseline preview |
| `psa` | `PSA-Type` secret | Which PSA (`connectwise`, `autotask`, `halopsa`, `kaseyabms`, `syncro`, `zendesk`) |
| `create_psa_company` | `false` | ConnectWise only. `true`: when ConnectWise has no company with exactly this name, create it (with a free identifier) instead of stopping. |
| `primary_contact_name`, `primary_contact_email` | empty | With a ConnectWise create: the client's main contact, created and set as the company's default contact. A managed services agreement is created too. Without a contact, neither is created. |
| `agreement_type`, `agreement_name` | first type with "managed" in its name; `<company_name> Managed Services` | The ConnectWise agreement created with the company |
| `products` | empty | The services the client bought, comma separated. Used by the `planner` step. |
| `cloudradial_company` | empty (the shared CloudRadial secrets) | An AutomationAI company whose company-scoped `CloudRadial-*` secrets point at the portal to set up |
| `steps` | `psa,portal,ticket` | Run only these parts, comma separated: `psa` (ConnectWise company, contact, agreement), `portal` (CloudRadial company, link, domain, group), `ticket`, `planner` (Planner cards: the agreement and `products` as done, Onboarding project in progress, Connect Microsoft 365 recommended) and `landcards` (prospect cards, see [Set Up a Prospect](../prospect-portal-setup/)). The PSA isn't read when neither `psa` nor `ticket` is included. |
| `confirm` | `false` | `false`: preview only, nothing changes. `true`: create the company and open the ticket. |

Default checklist:

1. Confirm the signed agreement, the billing contact and the service start date.
2. Collect admin access: Microsoft 365 (through GDAP), the domain registrar and line-of-business apps.
3. Link the company to its Microsoft 365 tenant in CloudRadial and check that users sync.
4. Install the RMM agent on every computer and check that endpoints appear in CloudRadial.
5. Document the network: firewall, switches, Wi-Fi, internet provider and IP ranges.
6. Confirm backups for servers and Microsoft 365, and run a test restore.
7. Create two break-glass admin accounts and store them in the password vault.
8. Review the Microsoft 365 security baseline report with the client and agree a rollout date.
9. Send the portal welcome email and walk the main contact through the portal.
10. Hold the 30-day check-in and close out onboarding.

## Output

`status` (`pending_confirmation` on a preview with changes to make, `success`, `rejected`, `incomplete` or `error`), `message`, `public_note` (client-safe, confirm runs only), `internal_note`, `ticket_id`, `actions`, `warnings`, plus `company_id`, `planned` (every change, in order), `cloudradial` (what was set, and the integration note), `psa` (PSA company, ticket and checklist), `m365` (tenant, licence, security defaults, each group and policy with what would happen, the summary, next steps and policy definitions), `report` (where it was written) and `report_html` when it wasn't archived.

## Import & test

1. AutomationAI > **Workflows > Import** `new-client-onboarding.yml`. **Publish** and **deploy** it to the runner that holds your CloudRadial and PSA secrets.
2. Run it by hand with the first step's Test Input, changing `company_name` and `primary_domain` to a test client that exists in your PSA. Leave `confirm` false. Check the message lists the planned changes and the `m365` output shows the tenant you expect. Nothing is written.
3. Run again with `confirm` true. Check the new company in CloudRadial (name, PSA link, domain, group), the ticket and its checklist in the PSA, the internal note, and the "Microsoft 365 security baseline (preview)" item in the company's Onboarding report archive. Confirm that no group or policy was created in the client's tenant.
4. Run the same input again: it should be rejected because the company now exists.

## Proven live

On 2026-12-23 version 1.0.1 ran against a HaloPSA sandbox and a demo CloudRadial portal, for a demo client that already existed in HaloPSA, with `include_m365` set to `false`:

1. **Preview.** It found the client in HaloPSA by name and listed three changes: create the company, add its domain and open the ticket. Nothing was written.
2. **Client already in CloudRadial.** A preview for a client that was already there was rejected, with that company's number in the message.
3. **Live run.** It created the CloudRadial company, linked it to the HaloPSA client, added the domain as the default, opened one ticket with the 10 checklist items and added the internal note.
4. **Rerun after a rename.** An AI triage tool in the sandbox had renamed the ticket, and it was now a project task with another team. A rerun with `company_id`, and no `ticket_id`, still found it. It added one internal note and opened no second ticket.

**Not yet proven live:**

- The other PSAs, including creating the company, contact and agreement in ConnectWise.
- The Microsoft 365 baseline and its report in the Report Archives.
- Adding the company to a `company_group`, a custom `checklist` and `ticket_queue`.

To change the steps, edit `src/*.ps1`, then run `node src/build.js` (it pastes in the shared libraries) and `pwsh -NoProfile -File src/test.ps1`. Never edit the `.yml` by hand. `build.js` also writes [Set Up a Prospect in the Portal](../prospect-portal-setup/prospect-portal-setup.yml) from the same steps, with `steps` defaulting to `portal,landcards`, so a change here reaches both.
