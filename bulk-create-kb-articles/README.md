# Add Many KB Articles at Once

Give it a list of articles and they're created in a client's knowledge base in your CloudRadial portal. Any article that already exists is skipped, so nothing is duplicated.

## See it in action

![Five new articles appear in the client's Knowledge Base, sorted into their categories](media/demo.gif)

| The client's Knowledge Base after a run | One of the new articles |
|---|---|
| ![Knowledge Base showing the new articles under Accounts, Email, Getting Connected and Printing](media/01-knowledge-base.png) | ![The Connect to the Office Wi-Fi article, with its steps and author](media/02-article.png) |

## What happens

A technician runs it in AutomationAI with a company name and a list of articles. Each article needs a subject and its body text (the body can include formatting), and can also have a category and author.

The workflow finds the company and reads the subjects of the articles already there. Then it creates the new articles one at a time, so a long list never stalls partway through. When it's done, you get a result for each article (created, skipped or error) and a one-line summary, such as "2 created, 1 skipped (already there), 0 errors".

It replaces the old CSV import script.

## What it protects

- **No duplicates.** Each subject is checked first, and a subject listed twice is created once. Running the same list again won't create an article twice.
- **One bad article doesn't stop the rest.** If one article fails, it's reported as an error and the others are still created.
- **No made-up content.** It uses only the text you give it. If the company name matches more than one company, it stops and asks for the company ID instead.

## Works with

CloudRadial only. No PSA is needed.

## What you need

- AutomationAI, with a runner
- Your CloudRadial API keys saved on the runner as `CloudRadial-BaseUrl`, `CloudRadial-PublicKey` and `CloudRadial-PrivateKey` (the same keys other CloudRadial workflows use)

## Set it up

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/blob/main/bulk-create-kb-articles/bulk-create-kb-articles.yml).
2. Go to **Workflows > Import** and upload it.
3. Open the **Find existing articles** and **Create article** steps. Under **Company**, pick the company whose runner keys should be used, then save.
4. Click **Publish**, then **Deploy**.
5. Open the workflow and run it from **Test** with the company name and your list of articles. The technical details show the exact format.

**Test it.** Run it for a test company with one new article and one whose subject already exists, and check that only the new one is created.

## Need more detail?

See the [technical details](https://github.com/cloudradial/Automations/tree/main/bulk-create-kb-articles#technical-details) for the input format and how the workflow is built.

---

## Technical details

**Formerly:** Article Bulk Import script | **Marketplace ID:** AAI-00025 | **Type:** Workflow | **Version:** 2.0.0

## Files

| What | Link |
|---|---|
| View `bulk-create-kb-articles.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/bulk-create-kb-articles/bulk-create-kb-articles.yml) |
| All files in this automation | [bulk-create-kb-articles](https://github.com/cloudradial/Automations/tree/main/bulk-create-kb-articles) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/bulk-create-kb-articles) |
| Marketplace listing | [AAI-00025](https://automations.cloudradial.com/marketplace/AAI-00025) |

## How it works

`Start → Read articles → Find existing articles → Create article (For Each) → Summarize → End`

| Step | Type | What it does |
|---|---|---|
| Read articles | PowerShell | Validates the run input and normalises each article. |
| Find existing articles | PowerShell | Resolves `companyName` to a company ID (if needed), pages through the company's articles (`/v2/odata/article`, 200 at a time), and splits the list into `toCreate` and `skipped`. Read-only. |
| Create article | For Each (PowerShell body) | One `POST /v2/article` per item. A failed item is recorded as an error and the loop continues. |
| Summarize | PowerShell | Combines the loop results with the skipped list into counts and a one-line summary. |

Version 1 handed the whole list to an agent in a single node. Long lists could hit the agent's turn limit before finishing, so version 2 splits the work into separate steps and does each create in its own loop iteration.

## Input

```json
{"companyName":"Acme Ltd","articles":[{"subject":"How to connect to the VPN","category":"Networking","body":"<p>Open the client and sign in.</p>"}]}
```

Pass `companyName` **or** `companyId`. Each article needs `subject` and `body`; `category` and `author` are optional. `body` is HTML.

## Notes

- Articles are created as soon as the run reaches them; there is no approval step. Test with a small list first.
- **Requires:** AutomationAI + runner secrets `CloudRadial-BaseUrl`, `CloudRadial-PublicKey`, `CloudRadial-PrivateKey`.
