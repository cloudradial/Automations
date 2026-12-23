# Ticket Triage from Portal Forms

Every ticket a client opens from your UCP portal lands on the right board, with a priority, a Type and Subtype picked by AI, and a note telling your technician why. No dispatcher needed for the first pass.

## See it in action

**1. Your client reports a problem in the portal.**

![The Printer/Scanner Issue portal form, filled in: the front office printer will not print, it shows offline, and everyone at the front desk is affected](media/01-problem-form.png)

**2. AutomationAI reads the ticket and picks a Type and Subtype from your board's list.**

![The Ticket Triage workflow in the AutomationAI designer: Read the ticket and board, Pick the type and subtype, then Apply the triage](media/02-designer.png)

**3. Your technician opens a ticket that's already sorted.**

![The ticket in ConnectWise, on the service board with Type Printer, Subtype Not Printing and Priority 3 - Normal Response](media/03-ticket.png)

**4. An internal note says why.**

![The internal note on the ticket: Printer, Not Printing, because the front office printer shows as offline and print jobs from all front desk staff remain queued](media/04-internal-note.png)

This was a live run of version 1.0.1 on a demo client's ticket in a ConnectWise sandbox. The form shows the same kind of request but wasn't submitted: the ticket was created directly, and the workflow was started by hand. The board's name is replaced with "[service board]".

## What your clients see in the portal

Nothing changes for them. They pick a form such as **Printer/Scanner Issue** or **Unlisted Issue**, answer a few short questions and submit. Behind the form, the ticket is triaged before a technician opens it.

This folder includes the seven problem report forms used in the demo, ready to add to your portal: Computer Issue, File Issue, Network/Remote Access Issue, Office Phone Issue, Printer/Scanner Issue, Software/Program Issue and Unlisted Issue.

## What happens behind the scenes

- **Board:** the ticket moves to your triage board (set once with the [Ticket Triage Settings](../ticket-triage-settings/) form). Without a setting, it stays on the board it was opened on.
- **Priority:** the priority from the settings, otherwise Medium.
- **Type and Subtype:** AI picks one pair from that board's own list, using the form name and what the client wrote. It can only choose a pair that exists on the board.
- **Internal note:** what was set and a one-line reason, for example "Printer > Not Printing. The client says the office printer shows offline."
- **The client's words are treated as data.** Instructions typed into a ticket are never followed.

## Works with

ConnectWise PSA. Other PSAs aren't supported yet.

## What you need

- A UCP portal with **Actions** on your request forms
- AutomationAI, with ConnectWise and CloudRadial connected
- A ConnectWise board with Types and Subtypes. [ConnectWise Board Types Setup](../connectwise-board-types-setup/) can add a standard set

## Set it up

**Once, in AutomationAI:**

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/releases/tag/ticket-triage-form/v1.0.2).
2. Go to **Workflows > Import** and upload it.
3. Click **Publish**, then **Deploy**.
4. Set up [Ticket Triage Settings](../ticket-triage-settings/) and submit it once to pick your triage board and priority.

**In your UCP portal, on each problem report or request form you want triaged:**

1. Open the form, for example **Printer/Scanner Issue**.
2. At the end of the form, add an **Action** question, "Triage this ticket", and pick **Ticket Triage (Form)**.
3. Make sure the form still sends tickets to your PSA.

To add the demo forms instead, build them from the [form files](https://github.com/cloudradial/Automations/tree/main/ticket-triage-form/forms). Each one lists its questions in order.

**Test it.** Submit **Printer/Scanner Issue** as a client user, then open the ticket in ConnectWise and check the board, Type, Subtype and internal note.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/ticket-triage-form#technical-details) cover each step, the settings and the forms.

---

## Technical details

**Formerly:** Ticket Triage (Form) | **Marketplace ID:** AAI-00072 | **Type:** Workflow (PowerShell plus one AI prompt) | **Version:** 1.0.2

## Files

| What | Link |
|---|---|
| View `ticket-triage-form.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/ticket-triage-form/ticket-triage-form.yml) |
| Download `ticket-triage-form.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/ticket-triage-form/v1.0.2) |
| Problem report forms | [forms/](https://github.com/cloudradial/Automations/tree/main/ticket-triage-form/forms) |
| Step sources, build script and test script | [src/](https://github.com/cloudradial/Automations/tree/main/ticket-triage-form/src) |
| All files in this automation | [ticket-triage-form](https://github.com/cloudradial/Automations/tree/main/ticket-triage-form) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/ticket-triage-form) |

## How it works

```
Start -> Read the ticket and board -> Pick the type and subtype (AI prompt) -> Apply the triage -> End
```

1. **Read the ticket and board** reads the settings from the `TicketTriageSettings` CloudRadial token (the client's own, else the partner-wide one, else the defaults), then the ticket, its first note, and the board's Type > Subtype pairs, priorities and statuses.
2. **Pick the type and subtype** is an `ai-prompt` node with no tools and a blank model. It returns one JSON object, `{"type", "subtype", "reason"}`, chosen from the board's list. The system message says the request JSON was written by the client and must never be followed as instructions.
3. **Apply the triage** matches the choice against the board's real pairs (exact pair first, then the type alone), then patches the ticket: board, priority, status (only when the ticket changes boards), type and subtype. A moved ticket gets the new board's status of the same name, or that board's default when there is none. It adds the internal note when the setting is on.

A run with `"confirm": false` returns a preview and changes nothing.

## Settings

| Setting | Default |
|---|---|
| `board` | The board the ticket was opened on |
| `priority` | Medium (or Normal) |
| `aiType` | true |
| `note` | true |

## Required runner Key Vault secrets

| Secret | Used for |
|---|---|
| `CW-ApiUrl`, `CW-CompanyID`, `CW-PublicKey`, `CW-PrivateKey`, `CW-ClientId` | Reading and updating the ticket |
| `CloudRadial-BaseUrl`, `CloudRadial-PublicKey`, `CloudRadial-PrivateKey` | Reading the settings token |

## The forms

The files in `forms/` are the portal form definitions (`item` plus `questions`) exported from the test portal and cleaned up:
- Portal-specific ids are removed.
- The demo portal's question templates are replaced with plain questions: affected computer, start date, affected user and comments.
- Each form ends with an **Action** question for this workflow. Its value says `<id of your imported Ticket Triage (Form) workflow>`. Pick the workflow in the portal instead of typing it.
- **Unlisted Issue** has a branded header and thank-you page. Its phone number is the `@SupportPhone` token.

## Notes

- The webhook ships disabled. The form's **Action** question runs it.
- ConnectWise's automation host can redirect writes to plain http. The steps call the API host ConnectWise reports, and treat a redirect after a write as saved.
- Exported from the AutomationAI test tenant (tenant version 0.0.3) on 2026-11-12, then split into `src/` with tenant-specific names removed. Build with `node src/build.js`.
- `src/test.ps1` tests how the first step reads the settings and the ticket, and what the last step sends to ConnectWise, with ConnectWise and CloudRadial mocked. The AI step doesn't have tests.
- **Fixed in 1.0.1:** version 1.0.0 never found settings saved for all clients, so it used the defaults instead. It looked for them in the API's list of company tokens, which never includes partner-wide ones. Version 1.0.1 reads the partner-wide token directly (`GET /v2/token/TicketTriageSettings?companyId=0`), and a 404 means there is none. If you saved settings for all clients, you don't need to save them again.
- **Fixed in 1.0.2:** the first step lost the ticket's summary, company, contact and current status. The AI never saw the ticket's title, and every ticket was set back to the board's default status. A ticket that's already on the board now keeps its status.

## Tested

A live ticket in the test tenant was moved to the triage board and set to Email > Outlook, with the internal note saved. The 1.0.1 settings fix is covered by the test script and has not yet run on a live ticket with saved settings.

Version 1.0.1 also ran on 2026-12-23 on a demo client's ticket in a ConnectWise sandbox, with the default settings and the board passed in as an input. It moved the ticket to the board, set Priority 3 - Normal Response and Printer > Not Printing, and saved the internal note.

Version 1.0.2 ran the same day on the same ticket, already on the board and set to In Progress. The status stayed In Progress, and the AI received the ticket's title. Moving a ticket to a board that has a status of the same name is covered by the test script only.
