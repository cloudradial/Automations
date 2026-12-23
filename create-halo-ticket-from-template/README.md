# Create a Halo Ticket from a Template

When a client submits a request form in your UCP portal, the HaloPSA ticket is created exactly as its Halo ticket template would create it, with every answer in its Halo custom field. Halo's mandatory fields no longer reject the request.

## See it in action

**1. A client fills in your request form.**

![The New Starter Request portal form, filled in with a demo starter's name, employee ID, start date and a laptop](media/01-portal-form.png)

**2. AutomationAI creates the Halo ticket from its template.**

![The workflow in the AutomationAI designer: Start, Create the Halo ticket, End](media/02-designer.png)

**3. The answers are in the ticket's own Halo fields.**

![The Additional Fields tab on the Halo ticket, with the first name, last name, employee ID, starting date and cost centre filled in](media/03-halo-ticket.png)

This was a live run in a HaloPSA sandbox with demo data, started by hand with the answers typed in. It filled 12 fields; the picture shows some of them. The form shows the same request but wasn't submitted.

## What your clients see in the portal

**The request form they already use.** The client fills in a form, for example a New Starter Request, and submits it.

**A ticket that's right first time.** The Halo ticket gets the template's ticket type, team, priority and status, and each answer lands in its own Halo field instead of the ticket description. Your technicians see the same ticket they'd get from Halo itself.

**No more silent failures.** CloudRadial's own submission can't fill Halo custom fields, so Halo rejects a ticket when one of them is mandatory, while the client still sees "submitted". This creates the ticket through Halo instead, so it gets through.

## What it protects

- **Mandatory answers are checked first.** If Halo needs an answer the form didn't give, no half-filled ticket is created, and the run names the missing field.
- **Halo's own choices.** A list answer must match one of Halo's options, and anything that doesn't is reported.
- **Built for migrated forms.** It reads each question's Field ID as the Halo custom field name, as the forms made by [Move HaloPSA Ticket Templates into CloudRadial Request Forms](https://github.com/cloudradial/Automations/tree/main/halo-template-migration) are set up.

## Works with

- **HaloPSA** only, by design: it reads Halo's ticket templates and custom fields.
- **Proven live:** a client's real form submission created a Halo ticket from its template, with the custom fields filled in.
- **Not yet checked one by one:** every kind of list and checkbox value on the finished ticket, so check your first ticket from each form.

## What you need

- A UCP portal with **Actions** on your request forms
- AutomationAI, with your Halo API details on the runner
- Request forms whose questions use the Halo custom field names as their Field IDs (the migration workflow makes these for you)

## Set it up

**Once, in AutomationAI:**

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/releases?q=create-halo-ticket-from-template&expanded=true).
2. Go to **Workflows > Import** and upload it.
3. Add your Halo API details to the runner. The [technical details](https://github.com/cloudradial/Automations/tree/main/create-halo-ticket-from-template#required-runner-key-vault-secrets) list exactly what to add.
4. Click **Publish**, then **Deploy**.

**In your UCP portal, on each Halo request form:**

1. At the end of the form, add an **Action** question and pick **Create a Halo Ticket from a Template**.
2. Forms made by the migration workflow are set not to send their own ticket to the PSA. For any other form, check the first submission doesn't create two tickets.

**Test it.** Submit the form once, then check the Halo ticket's type, team, priority and custom fields, and that there's only one ticket.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/create-halo-ticket-from-template#technical-details) cover how answers are matched to Halo fields, the mandatory-field checks, manual runs, and what has been proven live.

---

## Technical details

**Marketplace ID:** AAI-00080 | **Type:** Workflow (one PowerShell step, no AI) | **Version:** 1.1.0

## Files

Each version is published as a release, with `create-halo-ticket-from-template.yml` attached. Download the latest from the [**releases page**](https://github.com/cloudradial/Automations/releases?q=create-halo-ticket-from-template&expanded=true).

| What | Link |
|---|---|
| Download `create-halo-ticket-from-template.yml` (all versions) | [Releases](https://github.com/cloudradial/Automations/releases?q=create-halo-ticket-from-template&expanded=true) |
| View the current source | [`create-halo-ticket-from-template.yml`](https://github.com/cloudradial/Automations/blob/main/create-halo-ticket-from-template/create-halo-ticket-from-template.yml) |
| Step source, build script and test harness | [src/](https://github.com/cloudradial/Automations/tree/main/create-halo-ticket-from-template/src) |
| All files in this automation | [create-halo-ticket-from-template](https://github.com/cloudradial/Automations/tree/main/create-halo-ticket-from-template) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/create-halo-ticket-from-template) |

## Why it exists

CloudRadial's own ticket submission sends a form's answers in the ticket description, but it can't fill Halo **custom fields**. When a Halo ticket type makes custom fields mandatory, Halo rejects the ticket ("First Name is mandatory"), and the client still sees "submitted". CloudRadial then sends a Failed Ticket Advisory, and no ticket exists.

This workflow creates the ticket through Halo's API instead. Use it with the forms made by [Move HaloPSA Ticket Templates into CloudRadial Request Forms](https://github.com/cloudradial/Automations/tree/main/halo-template-migration). Each question's Field ID there is the Halo custom field name.

## How it works

One PowerShell step, no AI.

1. **Reads the submission.** It takes any of these, or one wrapped in `{trigger: ...}`:
   - **The form's AutomationAI Action payload:** each answer by Field ID, plus `ticket`, `company` (`psaId`) and `user` (`email`, `psaId`).
   - **CloudRadial's webhook payload:** `User`, `Company`, and `Ticket` with its `Questions`.
   - **A flat body.**
   - **Answers:** found by each question's Field ID. A token nobody filled (`@CFfirstName`) counts as missing.
2. **Finds the Halo template.** It uses the form's `haloTemplateId` answer or a `templateId` input. Failing that, it looks for the template whose name the form's subject starts with.
3. **Reads Halo.** It reads the template, its ticket type, the ticket type's field groups, and each custom field's definition and list values.
4. **Maps the answers.**
   - Text, memo and date answers go in as written.
   - A list answer becomes the matching Halo option. An option Halo doesn't have is a warning.
   - A checkbox becomes true or false.
   - **Missing mandatory answers:** if Halo makes a field mandatory and the form didn't answer it, nothing is created and the run names the field.
   - **Mandatory built-in fields:** a form can't fill one (for example Delivery Address), so it's a warning that names the Halo setting to change.
5. **Creates the ticket.** It uses the template's ticket type, priority, status, team and category, under the client (`CompanyPsaId`) and the user (`UserPsaId`, or the email as reported-by), with the custom fields filled in.
   - **A form submission** creates the ticket.
   - **A manual run** previews it (`status: pending_confirmation`) unless `confirm` is true.

## Set it up

1. **Import and deploy.** Import `create-halo-ticket-from-template.yml`, add the Halo secrets below to the runner vault, enable the webhook in **Properties**, then **Publish** and **Deploy**.
2. **Set up the forms.** On each form made from a Halo template:
   - attach this workflow as the form's **AutomationAI Action**. Actions run on every submission, whether or not the form sends to the PSA.
   - Forms made by the migration have Send to PSA off, set through the API; the form editor has no such switch. If CloudRadial still sends the ticket, Halo rejects it when a custom field is mandatory and this workflow creates the real one. For a form with no mandatory custom field, check the first submission for a duplicate ticket.
3. **Test it.** Submit the form once, and check the Halo ticket's type, team, priority and custom fields, and that there's only one ticket.

## Required runner Key Vault secrets

By name only.

| Secret | For |
|---|---|
| `Halo-ApiUrl`, `Halo-ClientId`, `Halo-ClientSecret` | Reading templates and fields, and creating tickets. The Halo API application needs to read ticket templates, ticket types, field groups and custom fields, and to create tickets. |

## Required Graph permissions

None.

## Inputs

| Field | Required | Meaning |
|---|---|---|
| The form submission | Yes | The AutomationAI Action payload (answers by Field ID, `company.psaId`, `user.psaId`, `user.email`, `ticket.subject`), or CloudRadial's webhook payload (`User.UserPsaId`, `User.UserEmail`, `Company.CompanyPsaId`, `Ticket.TicketSubject`, `Ticket.TicketDescription`, `Ticket.Questions`). The ticket description is the form's "Anything else" answer (Field ID `details`) when there is one. |
| `haloTemplateId` (a form answer) or `templateId` | No | The Halo template. Without it, the form's subject is matched to a template name. |
| `companyPsaId`, `userPsaId`, `userEmail`, `subject`, `description`, `fields` | No | The same values as a flat body, for a manual run. `fields` holds the answers by Halo field name. |
| `confirm` | No | A form submission creates the ticket. A manual run creates it only with `true`. |

## Output

| Field | Meaning |
|---|---|
| `status` | `success`, `pending_confirmation`, `incomplete` or `error` |
| `message` | What happened, in a sentence |
| `ticket_id` | The new Halo ticket number |
| `ticket` | The ticket that would be created (preview only) |
| `counts` | `ticketsCreated` and `fieldsFilled` |
| `actions`, `warnings` | What ran, and anything to check |

> The step logic lives in `src/create.ps1`. Run `node src/build.js` (it pastes `_shared/psa.ps1`) and `pwsh -NoProfile -File src/test.ps1` after changing it. Never edit the `.yml` by hand.

### Proven live

- **The read side.** The Halo template, ticket type, field group and custom field reads use the shapes proven by the migration workflow against a live Halo (2026-10-16 to 10-19), including "Visible - Required" being 3.
- **The whole route from a real form submission (2026-11-03).** The "New Starter Request" form made by the migration has an AutomationAI Action question pointing at this workflow. A client submission started run 6ef747e7 (integration trigger, version 0.0.4), which created Halo ticket 14956 from the "New Starter Request" template. Halo accepted the custom field shape (`{id, name, value}`) and the answers sent with it.
- **The mandatory-field case.** An earlier submission (run 4a95bf16) was rejected by Halo with "Justification is mandatory", the case described under Map the answers. The run failed with Halo's message and created nothing.
- **A manual run** (run 4cce7131, 2026-10-19) created Halo ticket 14743 with every custom field filled.

- **A second manual run (2026-12-23)** created Halo ticket 16182 from the "New Starter Request" template with 12 custom fields and no warnings. The ticket type, reporter, text answers, date and Cost Centre list value were read back on the ticket in Halo. The preview before it named five fields Halo marks required that had no answer yet.

### Not yet proven live

- **Each value type, checked field by field in Halo.** The ticket was accepted, but list values (the option id, and several ids joined with commas) and checkboxes (`true`/`false`) haven't each been checked on the Halo ticket. One single-choice list (Cost Centre) has. In the 2026-12-23 run the other list answers (hardware, shared drive, access type, administrator rights) weren't shown on Halo's Additional Fields tab, where the hardware question was unticked.
- **Fields Halo marks required that the form didn't answer.** Run 6ef747e7 warned about three (Access Type, Shared File Path, Administrator Rights Justification). This Halo didn't enforce them; one that does will reject the ticket and name the field.
- **A reporter email with no single Halo user** under the client files the ticket under Halo's general user (seen in run 6ef747e7). Add the user in Halo if the ticket should be reported by them.
- **The AutomationAI Action payload** shape is CloudRadial's form JSON, as proven by run 6ef747e7. A flat body works too.
- **A retried submission can create a second ticket.** Check Halo before resubmitting a failed run.
