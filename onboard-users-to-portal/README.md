# Onboard Many Portal Users at Once

Give it a list of people and they're added as portal users under the right company. Anyone who already has an account is skipped, so you never end up with duplicates.

## See it in action

**1. AutomationAI reads your list and creates the users who are missing.**

![The workflow in the AutomationAI designer: Read users, Find existing users, Create user, then Summarize](media/01-designer.png)

**2. The new users are in the client's Directory.**

![Ana Ortiz in the client Directory, Project Coordinator in Operations, with an email address](media/02-directory.png)

This was a live run with made-up people at a demo client. It created three users and skipped one who already had an account.

## What happens

A technician runs it in AutomationAI with a company name and a list of people (email, first name and last name, plus job title, department or phone if you have them).

The workflow finds the company and checks each email against that company's existing users. Then it adds the new people one at a time, so a long list never stalls partway through. When it's done, you get a result for each person (created, skipped or error) and a one-line summary, such as "3 created, 1 skipped (already there), 0 errors".

It replaces the old CSV import script.

## What it protects

- **No duplicates.** Each email is checked first, and an email listed twice is added once. Running the same list again won't create anyone twice.
- **One bad entry doesn't stop the rest.** If one person fails, it's reported as an error and the others are still added.
- **No guessing.** It uses only the details you give it. If the company name matches more than one company, it stops and asks for the company ID instead.

## Works with

CloudRadial only. No PSA is needed.

## What you need

- AutomationAI, with a runner
- Your CloudRadial API keys saved on the runner as `CloudRadial-BaseUrl`, `CloudRadial-PublicKey` and `CloudRadial-PrivateKey` (the same keys other CloudRadial workflows use)

## Set it up

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/blob/main/onboard-users-to-portal/onboard-users-to-portal.yml).
2. Go to **Workflows > Import** and upload it.
3. Open the **Find existing users** and **Create user** steps. Under **Company**, pick the company whose runner keys should be used, then save.
4. Click **Publish**, then **Deploy**.
5. Open the workflow and run it from **Test** with the company name and your list of people. The technical details show the exact format.

**Test it.** Run it for a test company with one new person and one person who already has an account, and check that only the new person is added.

## Need more detail?

See the [technical details](https://github.com/cloudradial/Automations/tree/main/onboard-users-to-portal#technical-details) for the input format and how the workflow is built.

---

## Technical details

**Formerly:** User Management bulk import script | **Marketplace ID:** AAI-00006 | **Type:** Workflow | **Version:** 2.0.0

## Files

| What | Link |
|---|---|
| View `onboard-users-to-portal.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/onboard-users-to-portal/onboard-users-to-portal.yml) |
| All files in this automation | [onboard-users-to-portal](https://github.com/cloudradial/Automations/tree/main/onboard-users-to-portal) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/onboard-users-to-portal) |
| Marketplace listing | [AAI-00006](https://automations.cloudradial.com/marketplace/AAI-00006) |

## How it works

`Start → Read users → Find existing users → Create user (For Each) → Summarize → End`

| Step | Type | What it does |
|---|---|---|
| Read users | PowerShell | Validates the run input and normalises each person. |
| Find existing users | PowerShell | Resolves `companyName` to a company ID (if needed), pages through the company's users (`/v2/odata/user`, 200 at a time), and splits the list into `toCreate` and `skipped` by email. Read-only. |
| Create user | For Each (PowerShell body) | One `POST /v2/user` per person. A failed person is recorded as an error and the loop continues. |
| Summarize | PowerShell | Combines the loop results with the skipped list into counts and a one-line summary. |

Version 1 handed the whole list to an agent in a single node, with an approval for every new user. Long lists could hit the agent's turn limit before finishing, so version 2 splits the work into separate steps and does each create in its own loop iteration.

## Input

```json
{"companyName":"Acme Ltd","users":[{"email":"ann.lee@acme.com","firstName":"Ann","lastName":"Lee","title":"Operations"},{"email":"bo.ng@acme.com","firstName":"Bo","lastName":"Ng"}]}
```

Pass `companyName` **or** `companyId`. Each user needs `email`, `firstName` and `lastName`; `title`, `department` and `phoneNumber` are optional. Up to 500 users per run.

## Notes

- Users are created as soon as the run reaches them; there is no approval step. Test with a small list first.
- **Requires:** AutomationAI + runner secrets `CloudRadial-BaseUrl`, `CloudRadial-PublicKey`, `CloudRadial-PrivateKey`.
