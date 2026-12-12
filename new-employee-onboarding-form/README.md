# Onboard a New Employee from a Portal Form

A manager fills in one portal form for a new starter. AutomationAI creates the Microsoft 365 account, assigns the license and adds the groups. A technician approves every change in the Inbox before it runs.

## What your clients see in the portal

A **New employee** form: first name, last name, job title, department, manager, license, groups, start date and an optional mail domain.

## What happens behind the scenes

- **Builds the sign-in name** as `firstname.lastname@domain`. The domain is taken from the form, or from the requester's own email. If that account already exists, nothing changes and the conflict is reported.
- **Creates the user** with a random temporary password and "change at next sign-in". The password is never written to the output, the note or the ticket.
- **Sets job title and department.** It sets the manager only if an available tool supports it; otherwise it reports the manager as not set.
- **Assigns the license** after checking that a seat is free. If no seat is free, it skips this step and reports it.
- **Adds the user to each group** that exists and lists any it can't find.
- **Approval first:** every change waits in the AutomationAI Inbox until a technician approves it.
- **Adds an internal note to the ticket** summing up each step, including a reminder to issue a Temporary Access Pass on the start date.

## Works with

Microsoft 365 and Microsoft Entra ID through the Microsoft 365 and Microsoft Entra ID extensions.

## What you need

- A UCP portal with **Actions** on your request forms
- AutomationAI with the **Microsoft 365** and **Microsoft Entra ID** extensions set up on your runner
- The client's Microsoft tenant ID saved on the company in CloudRadial
- To post the summary on the ticket: the `PSA-Type` secret (`connectwise`, `autotask`, `halopsa`, `kaseyabms`, `syncro` or `zendesk`) and your PSA's secrets in the runner Key Vault, with the same names as its catalog extension. Without them the run still finishes, and the summary stays in the run.

## Set it up

**Once, in AutomationAI:**

1. **Download** [`new-employee-onboarding-form.yml`](https://github.com/cloudradial/Automations/blob/main/new-employee-onboarding-form/new-employee-onboarding-form.yml).
2. Go to **Workflows > Import** and upload it.
3. Click **Publish**, then **Deploy** to your runner.

**In your UCP portal, add the New employee form** with these questions:

1. **Comment**, "Subject", default value `New employee`, ticked as the subject.
2. **Text**, "First name", required. Field ID `firstName`.
3. **Text**, "Last name", required. Field ID `lastName`.
4. **Text**, "Job title". Field ID `jobTitle`.
5. **Text**, "Department". Field ID `department`.
6. **Email**, "Manager". Field ID `manager`.
7. **Text**, "License", for example `Microsoft 365 Business Premium`. Field ID `license`.
8. **Text**, "Groups", separated by commas. Field ID `groups`.
9. **Date**, "Start date". Field ID `startDate`.
10. **Text**, "Mail domain", optional. Field ID `emailDomain`.
11. **Action**, "Set them up", and pick **New Employee Onboarding (UCP form)**.

**Test it.** Use a test name in a test tenant. Submit the form, approve each step in the AutomationAI Inbox, and check the new user, license and groups in Microsoft 365. Then delete the test user.

---

## Technical details

**Marketplace ID:** Not listed | **Type:** Workflow (PowerShell reader, one Agent, one AI Prompt, PowerShell note writer) | **Version:** 0.2.1

## How it works

```
Start -> Read UCP Request -> Request Valid? -> Provision New Employee (Agent) -> Internal Note Summary -> Post Note to Ticket -> End
                                          \-> End Rejected
```

**Read UCP Request** (PowerShell) reads the answers by Field ID and the portal's `ticket`, `company` and `user` objects. It splits `groups` on commas or semicolons and falls back to the requester's mail domain. It sets `valid` to `no` if the first name, last name or domain is missing.

**Provision New Employee** (Agent, `autoApprove: false`) uses `microsoft-365` and `microsoft-entra-id`. It returns `upn`, `created`, `licenseAssigned`, `groupsAdded`, `groupsNotFound`, `managerSet` and `note`.

**Internal Note Summary** (AI Prompt) writes the note as `summary`. Its `maxTokens` is 1500 because reasoning models count their thinking against it; at 300 the note often came back empty.

**Post Note to Ticket** (PowerShell, `_shared/psa.ps1`) adds `summary` to the portal's PSA ticket (`ticket.id`) as an internal, technician-only note titled "Onboarding summary". The note ends with a `[new-employee-onboarding-form: ticket <id>]` marker, so a rerun for the same ticket finds it and doesn't add it twice. It never fails the run: with no ticket number, no summary, no PSA set up or a failed write, it returns `posted: false` and says why in `message`. Its output is `posted`, `status` (`written`, `already-present`, `skipped` or `failed`), `ticketId`, `message` and `warnings`.

## Notes

- The Microsoft 365 extension cannot set a manager, so expect "manager not set" unless your Entra ID extension can.
- Tested on 2026-12-10 in an AutomationAI test tenant: a request with no last name ends at **End Rejected**. The account creation path has not yet been run against a test tenant.
- Post Note to Ticket is the same step as in [Offboard a Departing Employee](../employee-offboarding-form/), tested there on 2026-12-12 against ConnectWise staging. A local strict-mode test covers it here too.
