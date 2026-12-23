# Build a Client's Onboarding and Offboarding Forms From Their Own Tickets

This automation reads one client's past PSA tickets and documentation, works out how that client really onboards and offboards employees, and builds two request forms in the client's CloudRadial portal: "Onboard a New Employee" and "Offboard an Employee". Each form asks the standard questions plus the ones this client needs (their apps, offices, equipment), and carries the checklist as ticket tasks.

## See it in action

**1. You run it for one client, and an AI agent reads that client's past tickets.**

![The workflow in the AutomationAI designer: Read the request, Research the client, then Build the portal forms](media/01-designer.png)

**2. The client gets an onboarding form in their portal.**

![The Onboard a New Employee form it built: an introduction naming the client's apps, then name, job title, department, manager, start date and Microsoft 365 licence](media/02-onboarding-form.png)

**3. It asks the questions this client's own tickets showed were needed.**

![The client's own questions on the onboarding form: SharePoint sites, shared mailboxes, Salesforce and GlobalProtect VPN, each with the ticket it came from](media/03-onboarding-client-questions.png)

**4. The client gets a matching offboarding form.**

![The Offboard an Employee form it built, ending with a question about temporary leave that came from one of the client's tickets](media/04-offboarding-form.png)

This was a live run for a demo client, using tickets in an Autotask sandbox. The new forms start out visible to Admin users only, so you can check them first. The ticket numbers under some questions show you why each one is there. Edit that help text before you open the forms to the client.

## What happens

1. You run it by hand for one client, with the client's name.
2. An AI agent finds the client in your PSA and reads the last 24 months of tickets about new starters, leavers, account disables and access requests. It reads the notes on the most useful ones.
3. It checks your documentation: the AutomationAI knowledge base and IT Glue.
4. From that evidence it writes an onboarding checklist, an offboarding checklist and the extra questions this client's forms should ask, each with the ticket or document it came from.
5. The workflow turns that into two portal forms for the client:
   - the standard questions, with the Field IDs the [New Employee Onboarding](https://github.com/cloudradial/Automations/tree/main/new-employee-onboarding-form) and [Employee Offboarding](https://github.com/cloudradial/Automations/tree/main/employee-offboarding-form) workflows read
   - the client's own extra questions
   - the checklist as ticket tasks, which CloudRadial adds to the PSA ticket
   - optionally, an Action that runs your onboarding or offboarding workflow when the form is sent
6. The run output lists every question and task, the evidence, what the agent couldn't find, and the next steps.

## What it protects

- **Read-only research.** The agent never changes a ticket, a document or the portal.
- **Previews first.** Until the run input says `"confirm": true`, nothing is created; the run output shows the forms it would build.
- **No duplicates or overwrites.** If the client already has a form with the same name, it is left alone and reported.
- **No secrets in forms.** The agent never copies a password, licence key or personal contact detail, and names people only by their role.
- **One client only.** If the name matches no CloudRadial company, or more than one, nothing is created.

## Works with

- **PSA:** ConnectWise PSA as shipped. Autotask or HaloPSA by changing one setting (see the technical details).
- **Documentation:** IT Glue (optional) and the AutomationAI knowledge base.
- **Portal:** CloudRadial service catalog forms.
- **Pairs with:** [User Onboarding Orchestrator](https://automations.cloudradial.com/marketplace/AAI-00040) and the onboarding and offboarding form workflows, which act on the forms this one builds.

## What you need

- AutomationAI, with CloudRadial API keys on the runner
- The connectwise-manage extension installed and connected (or your PSA's extension, see below)
- The it-glue extension, if you use IT Glue

## Set it up

1. **Download** the files from the [release](https://github.com/cloudradial/Automations/releases/tag/client-onboarding-offboarding-forms/v1.0.0).
2. Import `client-lifecycle-researcher.agent.yml` on **Agents > Custom > Import**.
3. Import `client-onboarding-offboarding-forms.yml` on **Workflows > Import**, publish it and deploy it to your runner.
4. Run it for one client with `{"companyName": "Contoso Ltd"}` and read the preview in the run output.
5. Run it again with `"confirm": true` to create the forms, then open them in the portal, check who can see them and send a test request.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/client-onboarding-offboarding-forms#technical-details) cover the agent, the run input and what was tested.

---

## Technical details

**Formerly:** Build Onboarding and Offboarding Forms for a Client 0.0.5 and Client Lifecycle Researcher 0.1.1 | **Marketplace ID:** [AAI-00105](https://automations.cloudradial.com/marketplace/AAI-00105) | **Type:** Workflow plus agent | **Version:** 1.0.0 (agent 1.0.0)

## Files

Each version is published as a release, with this automation's `.yml` files attached. Download them from the [**release**](https://github.com/cloudradial/Automations/releases/tag/client-onboarding-offboarding-forms/v1.0.0).

| What | Link |
|---|---|
| View `client-onboarding-offboarding-forms.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/client-onboarding-offboarding-forms/client-onboarding-offboarding-forms.yml) |
| View the agent | [GitHub](https://github.com/cloudradial/Automations/blob/main/client-onboarding-offboarding-forms/client-lifecycle-researcher.agent.yml) |
| Download all files | [Release](https://github.com/cloudradial/Automations/releases/tag/client-onboarding-offboarding-forms/v1.0.0) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/client-onboarding-offboarding-forms) |

## How it works

| Step | Type | What it does |
|---|---|---|
| Read the request | PowerShell | Checks the run input and writes the research brief, including the standard Field IDs the agent must not propose again. Stops with a message for a missing name or a bad value. Writes nothing. |
| Research the client | Agent `client-lifecycle-researcher` | Reads the PSA and documentation (read-only) and returns `onboardingChecklist`, `offboardingChecklist`, `apps`, `sites`, `departments`, `licences`, `onboardingQuestions` (at most 8), `offboardingQuestions` (at most 6), `evidence`, `gaps` and `summary`. `allowedExtensions`: connectwise-manage, it-glue. |
| Build the portal forms | PowerShell (`_shared/cloudradial.ps1`) | Finds the CloudRadial company by name, pre-fills the email domain from the client's portal users, skips a form whose name already exists, and with `confirm: true` creates each form with `POST /v2/catalog` (sent to the PSA with the `@DefaultBoard`, `@DefaultStatus` and `@DefaultPriority` tokens, checklist joined with `^`) and its questions with `POST /v2/catalogquestion`. |

The build step cleans the agent's questions: a Field ID must be camelCase letters and digits and not already used, an unknown type becomes text, and a dropdown with fewer than two choices becomes text. Only Microsoft 365 plan names go in the licence dropdown; anything else is listed in the warnings.

## Using another PSA

The agent has no fixed extensions: the workflow's **Research the client** step decides what it may use in `allowedExtensions`. Replace `connectwise-manage` with `autotask-psa` or `halo-psa-readonly`, and `it-glue` with `hudu` if you use Hudu. Keep the total under OpenAI's 128-tool limit: connectwise-manage (70) plus it-glue (37) is 107 tools.

## Run input

| Field | Required | Default | Meaning |
|---|---|---|---|
| `companyName` | Yes | | The client's name in CloudRadial. |
| `psaCompanyName` | No | `companyName` | The client's name in the PSA, when it differs. |
| `forms` | No | `both` | `both`, `onboarding` or `offboarding`. |
| `lookbackMonths` | No | `24` | How far back to read tickets, 3 to 60. |
| `confirm` | No | `false` | `true` creates the forms; otherwise preview only. |
| `category` | No | `People` | The portal catalog category for the forms. |
| `onboardingFormName` | No | `Onboard a New Employee` | Name of the onboarding form. |
| `offboardingFormName` | No | `Offboard an Employee` | Name of the offboarding form. |
| `visibleTo` | No | `Admin` | The portal security group that sees the forms. |
| `onboardingWorkflowId` | No | | AutomationAI workflow id the onboarding form's Action runs. |
| `offboardingWorkflowId` | No | | AutomationAI workflow id the offboarding form's Action runs. |
| `cloudradialCompany` | No | | Suffix of the CloudRadial keys to use (`CloudRadial-BaseUrl-<suffix>` and so on), for a runner that holds several partners' keys. |

Standard Field IDs: onboarding `firstName`, `lastName`, `jobTitle`, `department`, `manager`, `license`, `groups`, `startDate`, `emailDomain`; offboarding `departingUserEmail`, `lastDay`, `forwardTo`, `autoReplyMessage`, `convertToShared`, `retireDevices`.

## Tested

- Mocked strict-mode test of the PowerShell steps: the request step rejects a missing input and lists every bad value; preview writes nothing, cleans the agent's questions (duplicate, invalid and one-choice questions) and pre-fills the email domain; with confirm it creates a new form with all its questions, the tasks and the Action question, and skips a form that already exists; it stops without the agent's checklists, when the company isn't found and when the name matches more than one company.
- Preview run in a test tenant on 2026-12-14 (ConnectWise runner): every step succeeded and nothing was written. The agent matched the client in ConnectWise and returned 10 onboarding and 8 offboarding tasks and 7 extra onboarding questions (office, reference user, VPN, email, computer, printers and more). IT Glue was reported as not connected (no IT Glue secret on the runner).
- Live run on 2026-12-22 (Autotask sandbox, demo client, `connectwise-manage` replaced with `autotask-psa`, installed agent 0.1.1): the preview wrote nothing, then `confirm: true` created "Onboard a New Employee" (14 questions, 8 ticket tasks) and "Offboard an Employee" (9 questions, 9 ticket tasks), visible to Admin only. Both forms and their tasks were read back through the CloudRadial API. IT Glue wasn't connected and was reported as a gap.
- When several PSA companies share a name, put the PSA company id in `psaCompanyName`. The sandbox has four demo companies with the same name, and the first preview read a different one than intended.
- If your CloudRadial keys belong to a company in AutomationAI instead of the runner, open **Build the portal forms** and set **Company** on the Settings tab before you publish. This run needed it.
- Not yet tested: submitting the created forms, a client with a connected IT Glue, and HaloPSA or Hudu.
