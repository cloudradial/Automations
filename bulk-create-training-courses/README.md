# Add Many Training Courses at Once

Give it a list of training courses and their lessons, and they're created in a client's portal, ready to assign. Courses that already exist are skipped, so nothing is duplicated.

## See it in action

**1. AutomationAI reads your list and creates the courses that are missing.**

![The workflow in the AutomationAI designer: Read courses, Find existing courses, Create course, then Summarize](media/01-designer.png)

**2. The new course is in the client's portal, with its lessons in order.**

![The Spotting Phishing Emails course: 10 minutes, 3 lessons, pass mark 70%, with Check the sender, Pause before you click and Report it](media/02-new-course.png)

This was a live run in a demo client's portal. It created two courses, with three and two lessons, and skipped one that already existed.

## What happens

You run it from AutomationAI with a company name and your list of courses. The workflow reads the names of the courses already in that company's portal and skips any you've listed again. Then it creates the new courses one at a time: first the course, then its lessons in order.

When it finishes, you get a short result for each course: created (with how many lessons), skipped, or failed. Your clients just see the new courses in their portal, ready for you to assign.

## What it protects

- **No duplicates.** It looks for each course by name first, so running the same list twice won't create copies.
- **Long lists finish.** Each course is created in its own step, so a long list never stalls partway through.
- **One bad course doesn't stop the rest.** A course that fails is reported as an error and the others are still created.
- **Nothing is made up.** It only creates the courses and lessons you gave it, with the text you gave it.
- **The right company.** If the company name matches more than one company, it stops and asks for the company ID instead of guessing.

## Works with

CloudRadial only. No PSA is needed.

## What you need

- AutomationAI, with a runner
- Your CloudRadial API keys saved on the runner as `CloudRadial-BaseUrl`, `CloudRadial-PublicKey` and `CloudRadial-PrivateKey` (the same keys other CloudRadial workflows use)

## Set it up

**Once, in AutomationAI:**

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/blob/main/bulk-create-training-courses/bulk-create-training-courses.yml).
2. Go to **Workflows > Import** and upload it.
3. Open the **Find existing courses** and **Create course** steps. Under **Company**, pick the company whose runner keys should be used, then save.
4. Click **Publish**, then **Deploy**.

**Each time you want to add courses:**

1. Open the workflow and go to **Test**.
2. Enter the company name and your list of courses. Each course needs a name. A short description, category, estimated time and lessons are optional. Each lesson needs a title and its text.
3. Run it.

**Test it.** Run it with one short course for a test company, then check the course and its lessons appear in that company's portal.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/bulk-create-training-courses#technical-details) show the exact list format, an example, and how the workflow is built.

---

## Technical details

**Formerly:** Course Bulk Import script | **Marketplace ID:** AAI-00026 | **Type:** Workflow | **Version:** 2.0.0

## Files

| What | Link |
|---|---|
| View `bulk-create-training-courses.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/bulk-create-training-courses/bulk-create-training-courses.yml) |
| All files in this automation | [bulk-create-training-courses](https://github.com/cloudradial/Automations/tree/main/bulk-create-training-courses) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/bulk-create-training-courses) |
| Marketplace listing | [AAI-00026](https://automations.cloudradial.com/marketplace/AAI-00026) |

## How it works

`Start → Read courses → Find existing courses → Create course (For Each) → Summarize → End`

| Step | Type | What it does |
|---|---|---|
| Read courses | PowerShell | Validates the run input and fills defaults (short description = name, category = General, 15 minutes, lesson order). |
| Find existing courses | PowerShell | Resolves `companyName` to a company ID (if needed), pages through the company's courses (`/v2/odata/course`, 200 at a time), and splits the list into `toCreate` and `skipped`. Read-only. |
| Create course | For Each (PowerShell body) | Per item: `POST /v2/course`, reads the new course ID (or looks it up by name), then `POST /v2/courselesson` for each lesson in order. A failed item is recorded as an error and the loop continues. |
| Summarize | PowerShell | Combines the loop results with the skipped list into counts and a one-line summary. |

Version 1 handed the whole list to an agent in a single node. Long lists could hit the agent's turn limit before finishing, so version 2 splits the work into separate steps and creates each course in its own loop iteration.

## Input

```json
{"companyName":"Acme Ltd","courses":[{"name":"Security Basics","shortDescription":"Core security habits","description":"Intro to security","category":"Security","estimatedTime":15,"lessons":[{"title":"Spotting phishing","overview":"Recognise phishing","text":"<p>Check the sender.</p>","order":1}]}]}
```

Pass `companyName` **or** `companyId`. Each course needs a `name`; `shortDescription`, `description`, `category`, `estimatedTime`, and a `lessons` array are optional. Each lesson needs `title` and `text`.

## Notes

- Courses are created as not required, valid for 12 months, with a 70% pass mark. Change these in the portal afterwards if needed.
- Courses are created as soon as the run reaches them; there is no approval step. Test with a small list first.
- **Requires:** AutomationAI + runner secrets `CloudRadial-BaseUrl`, `CloudRadial-PublicKey`, `CloudRadial-PrivateKey`.
