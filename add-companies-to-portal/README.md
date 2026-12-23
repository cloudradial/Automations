# Add Many Client Companies at Once

Give it a list of client companies and it adds them to CloudRadial for you. Companies that are already there are skipped, so nothing is duplicated.

## See it in action

**1. AutomationAI reads your list and creates the companies that are missing.**

![The workflow in the AutomationAI designer: Read companies, Find existing companies, Create company, then Summarize](media/01-designer.png)

**2. The new companies are in your Clients list.**

![Clients list filtered to the demo companies, showing the new Harbor Point Dental and Summit Ridge Logistics with their territories](media/02-new-companies.png)

This was a live run with demo companies. It created Harbor Point Dental and Summit Ridge Logistics, and skipped one company that was already there.

## What happens

A technician runs it in AutomationAI with a list of company names. You can also give an account manager, territory or PSA identifier for each company.

The workflow reads the names of the companies already in CloudRadial. Then it adds the new ones one at a time, so a long list never stalls partway through. When it's done, you get a result for each company (created, skipped or error) and a one-line summary, such as "2 created, 1 skipped (already there), 0 errors".

It replaces the old bulk-add script.

## What it protects

- **No duplicates.** Each name is checked first, and a name listed twice is added once. Running the same list again won't create a company twice.
- **One bad entry doesn't stop the rest.** If one company fails, it's reported as an error and the others are still added.
- **Nothing made up.** Only the details in your list are filled in.

## Works with

CloudRadial only. No PSA is needed.

## What you need

- AutomationAI, with a runner
- Your CloudRadial API keys saved on the runner as `CloudRadial-BaseUrl`, `CloudRadial-PublicKey` and `CloudRadial-PrivateKey` (the same keys other CloudRadial workflows use)

## Set it up

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/blob/main/add-companies-to-portal/add-companies-to-portal.yml).
2. Go to **Workflows > Import** and upload it.
3. Open the **Find existing companies** and **Create company** steps. Under **Company**, pick the company whose runner keys should be used, then save.
4. Click **Publish**, then **Deploy**.
5. Open the workflow and run it from **Test** with your list of companies. The technical details show the exact format.

**Test it.** Run it with one made-up name, such as "Contoso Test", and one company you already have, and check that only the new one appears under your clients.

## Need more detail?

See the [technical details](https://github.com/cloudradial/Automations/tree/main/add-companies-to-portal#technical-details) for the input format and how the workflow is built.

---

## Technical details

**Formerly:** Company Management bulk-add script | **Marketplace ID:** AAI-00002 | **Type:** Workflow | **Version:** 2.0.0

## Files

| What | Link |
|---|---|
| View `add-companies-to-portal.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/add-companies-to-portal/add-companies-to-portal.yml) |
| All files in this automation | [add-companies-to-portal](https://github.com/cloudradial/Automations/tree/main/add-companies-to-portal) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/add-companies-to-portal) |
| Marketplace listing | [AAI-00002](https://automations.cloudradial.com/marketplace/AAI-00002) |

## How it works

`Start → Read companies → Find existing companies → Create company (For Each) → Summarize → End`

| Step | Type | What it does |
|---|---|---|
| Read companies | PowerShell | Validates the run input (an object, a JSON array, or a list of names) and normalises each company. |
| Find existing companies | PowerShell | Pages through your companies (`/v2/odata/company`, 200 at a time) and splits the list into `toCreate` and `skipped` by name. Read-only. |
| Create company | For Each (PowerShell body) | One `POST /v2/company` per company. A failed company is recorded as an error and the loop continues. |
| Summarize | PowerShell | Combines the loop results with the skipped list into counts and a one-line summary. |

Version 1 handed the whole list to an agent in a single node, with an approval for every company. Long lists could hit the agent's turn limit before finishing, so version 2 splits the work into separate steps and does each create in its own loop iteration.

## Input

```json
{"companies":[{"name":"Acme Ltd","accountManager":"jsmith@msp.com","territory":"West"},{"name":"Globex Inc"}]}
```

Each company needs a `name`; `accountManager`, `territory` and `psaIdentifier` are optional. A bare JSON array, or a newline- or comma-separated list of names, also works. (The API doesn't accept address fields such as city, so version 2 no longer takes them.)

## Notes

- Companies are created as soon as the run reaches them; there is no approval step. Test with a small list first.
- **Requires:** AutomationAI + runner secrets `CloudRadial-BaseUrl`, `CloudRadial-PublicKey`, `CloudRadial-PrivateKey`.
