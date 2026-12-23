# Send Automation Results Wherever Your Team Works

Lets any automation finish by opening a ticket in your PSA, sending an email or handing the result back to ServiceAI, without rebuilding that step each time.

## See it in action

**Another automation hands its result to this step.**

![An example workflow in the AutomationAI designer: Start, the Deliver Result agent, then End](media/01-designer.png)

**Keep it in preview for Autotask tickets.** In our one live test on an Autotask sandbox, it created the same ticket 25 times. See [What was tested](#what-was-tested).

## What happens

This is a building block other automations use as their last step. When an automation has something to report (an audit, a briefing, an alert), it hands the result to this step and says where it should go:

- **A ticket in your PSA,** on the board or queue you choose, with an internal note for your team.
- **An email** to the people you name, sent through Postmark.
- **Back to ServiceAI,** with a client-friendly reply and a separate internal note, when ServiceAI started the automation.

Because every automation hands off to the same step, switching PSAs or moving from email to tickets is a setting change, not a rebuild.

## What it protects

- **It starts in preview.** Until you turn on sending, it only describes the ticket or email it would create.
- **It never guesses where a ticket goes.** If the board or queue isn't set, it stops and says so, even in preview, so you find out before you go live.
- **The same priority every time.** You decide which PSA priority low, medium, high and critical land on.
- **It only uses your PSA.** If the PSA it's told to use isn't connected, it stops instead of using another one.
- **Private detail stays private.** Technical detail goes only in internal notes, never in what your client sees.

## Works with

ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro and Zendesk, plus Postmark for email and ServiceAI.

- **ConnectWise PSA, Autotask and Kaseya BMS** need a board or queue set before tickets can be created.
- **Autotask** needs a due date from the automation, and works best with ids for the company, queue and priorities. Internal notes need your note type and publish ids; without them, the ticket is created and the note is skipped. **Keep it in preview on Autotask for now:** in our one live test it created the same ticket 25 times.
- **Kaseya BMS** also needs your note type for internal notes. Without it, the ticket is created and the note is skipped. Kaseya BMS tickets haven't been proven on a live PSA yet.

## What you need

- AutomationAI, with an AI provider set up (it uses your own)
- Your PSA's extension, connected in AutomationAI, for tickets
- The Postmark extension and a verified sender address, for email
- An automation that uses it, such as [Get a Weekly List of Warranty and Ownership Gaps](https://github.com/cloudradial/Automations/tree/main/weekly-fleet-audit)

## Set it up

1. **Download** the [agent file](https://github.com/cloudradial/Automations/releases/tag/deliver-result/v1.4.0).
2. Go to **Agents > Custom > AI Generate**, open **Author manually or import a .yml**, and choose **Upload .yml**.
3. Connect your PSA's extension, and Postmark if you'll send email.
4. In the automation that uses it, open the step that runs **Deliver Result** and allow your PSA (and Postmark for email).
5. In the same step, fill in where results go: the board or queue for tickets, or the people to email.
6. Run the automation once in preview and read what it would have sent.

## Optional settings

- **Priorities:** choose which PSA priority each level uses. Without this, it uses the PSA priority whose name matches the level, or your PSA's default.
- **From address and message stream** for email.
- **Going live** (not on Autotask yet): when the previews look right, turn on sending by re-importing the agent with preview switched off. This applies to every automation that uses it.

**Test it.** Run the automation that uses it for Contoso and check the preview names the right company, board and priority. If you go live, approve each step by hand the first time and confirm only one ticket or email arrives.

## Need more detail?

See the [technical details](https://github.com/cloudradial/Automations/tree/main/deliver-result#technical-details) for the inputs each calling step passes, how each PSA is handled, and how preview and going live work.

---

## Technical details

**Formerly:** Deliver Result | **Marketplace ID:** AAI-00039 | **Type:** Agent | **Version:** 1.4.0

## Files

Each version is published as a release, with this automation's `.yml` file(s) attached. Download it from the [**release**](https://github.com/cloudradial/Automations/releases/tag/deliver-result/v1.4.0).

**Import** [`deliver-result.agent.yml`](https://github.com/cloudradial/Automations/blob/main/deliver-result/deliver-result.agent.yml) on **Agents → Custom → AI Generate → Author manually or import a .yml → Upload .yml**. An agent only runs from a workflow that gives it a goal; these automations run this one:

- [Get a Weekly List of Warranty and Ownership Gaps](https://github.com/cloudradial/Automations/tree/main/weekly-fleet-audit)

| What | Link |
|---|---|
| View `deliver-result.agent.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/deliver-result/deliver-result.agent.yml) |
| Download `deliver-result.agent.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/deliver-result/v1.4.0) |
| Used by | [Get a Weekly List of Warranty and Ownership Gaps](https://github.com/cloudradial/Automations/tree/main/weekly-fleet-audit) |
| All files in this automation | [deliver-result](https://github.com/cloudradial/Automations/tree/main/deliver-result) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/deliver-result) |

## How it works

A reusable **agent** that other automations call as their last step, so they don't hardcode one PSA or one delivery method. Give it a result and a `channel`, and it delivers it:

| Channel | What happens |
|---|---|
| `psa` | Creates a ticket in whichever PSA extension the calling node allows (ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro or Zendesk), with an internal note. |
| `email` | Sends through the **Postmark** extension. |
| `serviceai` | Creates nothing, returns the ServiceAI contract (`status`, `public_note`, `internal_note`, `ticket_id`) for the calling Triage Action to post. |

## Pieces

| File | Type | Role |
|---|---|---|
| [`deliver-result.agent.yml`](https://github.com/cloudradial/Automations/blob/main/deliver-result/deliver-result.agent.yml) | `automationsAgent` | Slug `deliver-result`, v0.5.0. Requires only `postmark`; the PSA extension comes from the calling node. Keeps secrets and technical detail out of client-visible fields. Dry-run by default. |

## Install / run

1. Upload `deliver-result.agent.yml` on **Agents → Custom → AI Generate → Author manually or import a .yml → Upload .yml**. It's keyed on the slug, so if the agent is already installed, choose **Overwrite**.
2. Install and connect the extensions you'll deliver through: **Postmark** (catalog `postmark` 1.0.0, secrets `Postmark-ServerToken`, `Postmark-FromEmail`, `Postmark-ApiUrl`) and your PSA (`connectwise-manage`, `autotask-psa`, `halo-psa`, `kaseya-bms`, `syncro` or `zendesk-ticketing`). The agent doesn't require a PSA extension to install.
3. Nothing to set on the agent itself: AutomationAI has no screen for agent variables, and in testing a variable's value didn't reach the agent. The calling node passes the setup as inputs instead (step 4). The variables of the same name stay in the file as a fallback.
4. In the calling workflow, add an **Agent** node with `agentSlug: deliver-result` and set its `allowedExtensions` to the partner's PSA and/or `postmark`. In its input bindings pass `channel`, `subject`, `body`, the routing (`companyId` / `companyIdentifier` / `companyName` for PSA, `toEmail` for email), and the setup:
   - `defaultBoard`: the board / queue / group for new tickets. Required on ConnectWise PSA, Autotask and Kaseya BMS, where the agent fails rather than guess a board.
   - `priorityMap`: see below.
   - `dueDateTime`: Autotask only, the ticket's due date (ISO 8601). Required there; the agent fails without it. See [Autotask](#autotask-what-the-calling-step-needs).
   - `noteTypeId`: Kaseya BMS and Autotask, the tenant's note type id for internal notes. Without it the ticket is created and the note is skipped with a message.
   - `notePublishId`: Autotask only, the publish id that decides who sees the note. Needed with `noteTypeId`.
   - `fromEmail` (a verified Postmark sender; empty uses `Postmark-FromEmail`) and `messageStream` (default `outbound`) for email.

## Autotask: what the calling step needs

The Autotask rules are written against the catalog `autotask-psa` extension 2.5.7. Preview works, but the one live run created 25 copies of the ticket, so don't go live on Autotask yet; see [What was tested](#what-was-tested).

| Input | Pass | If you don't |
|---|---|---|
| `companyId` | The Autotask company id | Looks up `companyName` with one or two small searches; fails unless exactly one company matches |
| `defaultBoard` | The queue id | A queue name works, but needs the large lookup below |
| `priorityMap` | Priority ids, for example `{"low":"3","medium":"2","high":"1","critical":"4"}` with your own ids | Needs the large lookup below, then uses the priority whose name matches the level, or Autotask's default priority |
| `dueDateTime` | ISO 8601, for example `2026-12-29T17:00:00Z` | Fails and asks for it. The agent has no clock, so it can't work out a default; set the date in an earlier step |
| `noteTypeId`, `notePublishId` | The note type id and an **internal** publish id | Creates the ticket, skips the internal note and says so |

- **Pass ids where you can.** The extension's ticket field lookup (`at_get_ticket_field_values`) takes no filter: it always returns every ticket field with all its values. The agent calls it at most once, and only for a queue or priority that isn't an id. On a tenant with long lists, that one call may still be too much for the model.
- **Ids aren't checked.** The agent uses them as they are, so a wrong id shows up when the ticket is created, not in preview.
- **Status** is 1 (New).
- **Internal notes:** find both ids in your Autotask ticket note fields. `notePublishId` controls who can read the note, and the agent doesn't check it, so make sure it's an internal one. On our sandbox they are 3 (Task Notes) and 2 (Internal Project Team); yours may differ.
- **CC** isn't available in the extension's create-ticket tool, so the agent leaves it out and says so.

### What was tested

In preview on an Autotask sandbox on 2026-12-22, with agent 0.5.0. Nothing was created in any run:

| What the calling step passed | Runs | Result |
|---|---|---|
| All ids, a due date and both note ids | 6 of 6 | `preview`, with the exact ticket and note, in 12 to 34 seconds |
| The same, without the note ids | 1 of 1 | `preview`, and says the note would be skipped |
| A queue name and no `priorityMap` | 1 of 1 | `preview`, with the queue and priority found by name |
| No due date | 2 of 2 | `failed`, and asks for `dueDateTime` (run just before the last wording change, which didn't touch this rule) |

**Update from 0.4.0.** With all ids passed and an internal note, 0.4.0 stopped at the 25-turn limit in both test runs. Its default due date never worked either, because the agent isn't given the current date. The run history doesn't show the agent's tool calls, so the exact cause of the turn limit isn't proven. It stopped after 0.5.0 took the note ids as inputs, let the output leave out a ticket id, and told the agent not to try the create calls in dry run.

**Live on Autotask: don't use it yet.** On 2026-12-23, one live run of agent 0.5.0 (all ids, a due date and both note ids, `autoApprove: true`) created 25 copies of the same ticket in under two minutes, added no internal note, and stopped only at the 25-turn limit. The agent's instructions already say never to repeat a create call, so the wording doesn't prevent it. We don't know the cause, or whether tickets in other PSAs repeat too. For a first live run on any PSA, keep `autoApprove: false` on the Agent node, so you approve each create call and can stop a repeated one.

## Confirm in your tenant

- `requiredExtensionSlugs` lists only `postmark`. Up to 0.1.2 it also required `connectwise-manage`, so partners on another PSA had to edit the file before importing. Now the PSA comes from the calling node's `allowedExtensions`; if that has no PSA extension, a `psa` delivery fails and says so.
- **Kaseya BMS** uses the catalog `kaseya-bms` extension (1.1.0, made executable on 2026-10-28; before that it was a starter with no working tools). Ticket ids for account, queue, priority and status are resolved with `kaseya_bms_list_accounts` and `kaseya_bms_lookup`. Not yet proven by a live run.
- **Priority** is set the same way on every run. The `priority` input becomes one level (low; medium, also normal or empty; high; critical, also urgent or emergency). The level is looked up in `priorityMap`, a JSON object of level to PSA priority name or id, for example `{"low":"Priority 4 - Low","medium":"Priority 3 - Normal","high":"Priority 2 - High","critical":"Priority 1 - Critical"}`. Without a map, the agent uses the one PSA priority whose name contains the level word; if there isn't exactly one, it sets no priority, so the PSA's default applies (Autotask requires a priority, so there the agent sets Autotask's default itself). Up to 0.2.0 the agent chose a priority itself, and the same input could land on different priorities from run to run.
- The catalog **Postmark** extension (1.0.0) is the one to use; there's no need for a custom Postmark extension.
- The agent runs **dry-run by default**, see [Dry run and going live](#dry-run-and-going-live).

## Dry run and going live

`deliver-result.agent.yml` ships with `dryRunDefault: true`. In dry run the agent describes the ticket or email it *would* send, but sends nothing. A setup problem still fails in dry run: a missing `defaultBoard`, a PSA that isn't available, or a `priorityMap` value the PSA doesn't have (except Autotask ids, which aren't checked) returns `status: failed` with the reason, so a preview run shows what would break when you go live. AutomationAI has **no dry-run switch** on the workflow's Agent node, the deployment, or the agent's page. The setting lives only in the agent file, so going live means re-importing it:

1. Open `deliver-result.agent.yml` and change `dryRunDefault: true` to `dryRunDefault: false`.
2. On **Agents → Custom → AI Generate → Author manually or import a .yml**, choose **Upload .yml**, pick the edited file and choose **Overwrite**. It replaces the installed agent in place.
3. Run once with `autoApprove: false` on the calling Agent node, approve one create call only, and confirm it's live: the output should carry a real `ticketId` or `emailMessageId`.
4. To go back to preview, set it to `true` and re-import.

The change applies to **every** workflow that calls this agent. Keep the repo copy on `true`, so a fresh install always starts in preview.
