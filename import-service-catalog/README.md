# Load Your Request Forms into Any Portal

Give it a list of service request forms and their questions, and it builds them in a client's portal for you. Any form that already exists is skipped, so nothing is duplicated.

## See it in action

**1. AutomationAI reads your list and creates the forms that are missing.**

![The workflow in the AutomationAI designer: Read catalog items, Find existing catalog items, Create catalog item, then Summarize](media/01-designer.png)

**2. The new form is in the client's portal, ready to fill in.**

![The Request Software Access form, with a dropdown for the app, a text box for the reason and a manager name field](media/02-new-form.png)

This was a live run in a demo client's portal. It created two forms and skipped one that was already there.

## What happens

A technician runs it in AutomationAI with a company name and a list of forms. Each form needs a name and a category, for example "New Laptop Request" under Hardware. It can also have a description and questions like "Preferred model" or "Justification".

The workflow finds the company and reads the names of the forms already there. Then it creates the new forms one at a time, adding each form's questions in order, so a long list never stalls partway through. When it's done, you get a result for each form (created, skipped or error) and a one-line summary, such as "2 created, 1 skipped (already there), 0 errors".

New forms show on the client's **Request Service** page for everyone, ready to use. You can mark a form as a problem report instead, or limit it to certain groups.

It replaces the old export/import script.

## What it protects

- **No duplicates.** Each form name is checked first, and a name listed twice is created once. Running the same list again won't create a form twice.
- **One bad form doesn't stop the rest.** If one form fails, it's reported as an error and the others are still created.
- **Nothing made up.** Only the forms and questions in your list are created. If the company name matches more than one company, it stops and asks for the company ID instead.

## Works with

CloudRadial only. No PSA is needed.

You can also use it to **copy** forms from one portal to another: read the forms from the first portal, then feed that list in here.

## What you need

- AutomationAI, with a runner
- Your CloudRadial API keys saved on the runner as `CloudRadial-BaseUrl`, `CloudRadial-PublicKey` and `CloudRadial-PrivateKey` (the same keys other CloudRadial workflows use)

## Set it up

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/blob/main/import-service-catalog/import-service-catalog.yml).
2. Go to **Workflows > Import** and upload it.
3. Open the **Find existing catalog items** and **Create catalog item** steps. Under **Company**, pick the company whose runner keys should be used, then save.
4. Click **Publish**, then **Deploy**.
5. Open the workflow and run it from **Test** with the company name and your list of forms. The technical details show the exact format.

**Test it.** Run it for a test company with one new form and one whose name already exists, and check that only the new one appears on its Request Service page.

## Need more detail?

See the [technical details](https://github.com/cloudradial/Automations/tree/main/import-service-catalog#technical-details) for the input format and how the workflow is built.

---

## Technical details

**Formerly:** Service Catalog export/import script | **Marketplace ID:** AAI-00003 | **Type:** Workflow | **Version:** 2.0.0

## Files

| What | Link |
|---|---|
| View `import-service-catalog.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/import-service-catalog/import-service-catalog.yml) |
| All files in this automation | [import-service-catalog](https://github.com/cloudradial/Automations/tree/main/import-service-catalog) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/import-service-catalog) |
| Marketplace listing | [AAI-00003](https://automations.cloudradial.com/marketplace/AAI-00003) |

## How it works

`Start → Read catalog items → Find existing catalog items → Create catalog item (For Each) → Summarize → End`

| Step | Type | What it does |
|---|---|---|
| Read catalog items | PowerShell | Validates the run input and normalises each item and its questions (default question type, `order` in steps of 10, pipe-separated options turned into a comma list). |
| Find existing catalog items | PowerShell | Resolves `companyName` to a company ID (if needed), pages through the company's catalog items (`/v2/odata/catalog`, 200 at a time), and splits the list into `toCreate` and `skipped`. Read-only. |
| Create catalog item | For Each (PowerShell body) | One `POST /v2/catalog` per item (with `catalogUsage`, `groups`, `icon` and `selectText`), then one `POST /v2/catalogquestion` per question. A failed item is recorded as an error and the loop continues. |
| Summarize | PowerShell | Combines the loop results with the skipped list into counts and a one-line summary. |

Version 1 handed the whole list to an agent in a single node, with an approval for every form and question. Long lists could hit the agent's turn limit before finishing, so version 2 splits the work into separate steps and does each create in its own loop iteration.

## Input

```json
{"companyName":"Acme Ltd","catalogs":[{"subject":"New Laptop Request","category":"Hardware","shortDescription":"Request a new laptop","questions":[{"label":"Preferred model","placeholder":"e.g. Dell 5570"},{"label":"Justification","type":"MemoField"}]}]}
```

Pass `companyName` **or** `companyId`. Each catalog item needs `subject` and `category`. Optional per item:

- `shortDescription`, `description`, `icon` (Font Awesome class, default `fa fa-file-text-o`)
- `catalogUsage`: `Request` (default, shows on **Request Service**) or `Problem` (shows on **Report a Problem**)
- `groups`: comma-separated portal groups that can see the form (default `Everyone`)
- `questions`: each needs a `label`. `type` is one of `TextField`, `MemoField`, `DateField`, `MultiChoiceDropdown`, `MultiChoiceField`, `MultiSelectField` (default `MultiChoiceDropdown` when `options` are given, otherwise `TextField`). `options` (pipe- or comma-separated), `placeholder`, `defaultValue` and `isRequired` are optional.

## Notes

- Forms are created as soon as the run reaches them; there is no approval step. Test with a small list first.
- **Requires:** AutomationAI + runner secrets `CloudRadial-BaseUrl`, `CloudRadial-PublicKey`, `CloudRadial-PrivateKey`.
