# Ticket Triage Settings

A simple portal form for choosing how new tickets are triaged: which board they go to, their priority, whether AI picks the Type and Subtype, and whether a note is added. Set it once for every client, or differently for one client.

## See it in action

**1. Your team picks the triage rules on one form.**

![The Ticket Triage Settings portal form, with a board and priority chosen, AI Type and Subtype set to Yes and the internal note set to Yes](media/01-portal-form.png)

**2. AutomationAI checks the choices against ConnectWise and saves them.**

![The Ticket Triage: Save Settings workflow in the AutomationAI designer: one PowerShell step, Check and save the triage settings](media/02-designer.png)

**3. The request ticket says what was saved.**

![The internal note on the ticket: saved for Meridian Consulting (Demo Co.), board Test Board, priority Priority 3 - Normal Response, AI Type/Subtype on, internal note on](media/03-ticket-note.png)

This was a live run for a demo client in a ConnectWise sandbox, started by hand. The form wasn't submitted, and it lists a demo portal's sample boards and priorities, so its choices differ from the ones in the note. List your own ConnectWise board and priority names on the form. The logo and tagline are placeholders.

## What your clients see in the portal

Nothing. This is an admin-only form for your team. It drives [Ticket Triage from Portal Forms](../ticket-triage-form/).

## What happens behind the scenes

- **Checks before saving.** The board and priority must exist in ConnectWise. If not, nothing is saved and the ticket says what's wrong.
- **Saves the settings** as a CloudRadial token, for all clients or for the one client you name.
- **The client setting wins.** A client's own settings are used before the all-clients settings.

## Works with

ConnectWise PSA.

## What you need

- A UCP portal with **Actions** on your request forms
- AutomationAI, with ConnectWise and CloudRadial connected

## Set it up

**Once, in AutomationAI:**

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/releases/tag/ticket-triage-settings/v1.0.0).
2. Go to **Workflows > Import** and upload it.
3. Click **Publish**, then **Deploy**.

**In your UCP portal, add the Ticket Triage Settings form** to an admin-only category, with these questions:

1. **Comment**, "Subject", default value `Ticket Triage Settings`, ticked as the subject.
2. **PSA Board**, "Board", required. Field ID `triageBoard`.
3. **PSA Priority**, "Priority". Field ID `triagePriority`.
4. **Multiple choice**, "Let AI set the Type and Subtype", options `Yes,No`, default `Yes`. Field ID `triageAiType`.
5. **Multiple choice**, "Add an internal note", options `Yes,No`, default `Yes`. Field ID `triageNote`.
6. **Text**, "Apply to one client only (leave blank for all clients)". Field ID `triageCompany`.
7. **Action**, pick **Ticket Triage: Save Settings**.

The [form file](https://github.com/cloudradial/Automations/blob/main/ticket-triage-settings/forms/ticket-triage-settings.json) has every setting.

**Test it.** Submit the form with your board and leave the client blank. The ticket's note confirms what was saved.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/ticket-triage-settings#technical-details) show the token format.

---

## Technical details

**Formerly:** Ticket Triage: Save Settings | **Marketplace ID:** AAI-00073 | **Type:** Workflow (one PowerShell step, no AI) | **Version:** 1.0.0

## Files

| What | Link |
|---|---|
| View `ticket-triage-settings.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/ticket-triage-settings/ticket-triage-settings.yml) |
| Download `ticket-triage-settings.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/ticket-triage-settings/v1.0.0) |
| Portal form | [forms/ticket-triage-settings.json](https://github.com/cloudradial/Automations/blob/main/ticket-triage-settings/forms/ticket-triage-settings.json) |
| Step sources and build script | [src/](https://github.com/cloudradial/Automations/tree/main/ticket-triage-settings/src) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/ticket-triage-settings) |

## How it works

```
Start -> Check and save the triage settings -> End
```

The step reads the form's answers (by Field ID, else by label), checks the board (by name or id) and the priority in ConnectWise, and writes the `TicketTriageSettings` token:

```json
{"board": "Service Desk", "priority": "Priority 3 - Normal", "aiType": true, "note": true}
```

With no client named, the token is saved for company `0` (all clients). With a client named, it is saved for that CloudRadial company. A run with `"confirm": false` checks and previews without saving.

## Required runner Key Vault secrets

| Secret | Used for |
|---|---|
| `CW-ApiUrl`, `CW-CompanyID`, `CW-PublicKey`, `CW-PrivateKey`, `CW-ClientId` | Checking the board and priority |
| `CloudRadial-BaseUrl`, `CloudRadial-PublicKey`, `CloudRadial-PrivateKey` | Saving the token |

## Notes

- The webhook ships disabled. The form's **Action** question runs it.
- Exported from the AutomationAI test tenant (tenant version 0.0.2) on 2026-11-12, then split into `src/` with tenant-specific names removed. Build with `node src/build.js`.
- Tested live on 2026-12-18 against a ConnectWise sandbox with a demo client: a preview, then a save that wrote the client's `TicketTriageSettings` token and added the internal note to the request ticket. A strict-mode test harness (`src/test.ps1`) is still to be written.
