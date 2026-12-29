# Email Intake Prototype: Turn Support Emails into Tickets and Point People to the Right Form

**Prototype.** Every few minutes, AutomationAI reads unread mail in your shared support mailbox and sorts each email into a type of request. It then creates a ConnectWise ticket and replies with the ticket number. Where a portal form can automate the request, the reply includes a link to that form. Mail and PSA writes wait for approval.

## See it in action

**1. AutomationAI stops early if the mailbox isn't set up or there's no new mail. Otherwise it sorts each email, then creates the tickets and replies.**

![The workflow in the AutomationAI designer: Configure Intake, List Unread Mail, Classify Requests, Match Senders, Create Tickets, Reply, Mark Read, then Internal Note Summary, with early exits for Not Configured and Idle](media/01-designer.png)

**2. Nothing is created until someone approves it.**

![The approval request for one ticket: the summary, company, board and priority, the email text and the internal note, with Approve and Deny buttons](media/02-approval.png)

**3. The email becomes a ticket, with a note of its category.**

![The ConnectWise ticket, with the email about a laptop left on a train and the internal note giving the category as lostDevice](media/03-ticket.png)

The email is made up and stood in for a real mailbox. The workflow sorted it and wrote the ticket itself. This run didn't send a reply.

## What your clients see

A reply to their email with the new ticket number. For password, onboarding, offboarding and device requests, the reply also includes a link to the matching portal form, so the request can be automated next time.

## What happens behind the scenes

- **Reads unread mail** in one shared mailbox, oldest first, up to a set number per run.
- **Sorts each email** into one of: password (password or MFA reset), onboarding, offboarding, device, lost device, or other. Each one also gets a priority and a one-line ticket summary.
- **Creates a ConnectWise ticket.** The sender becomes the contact when their address matches exactly one active contact; otherwise the ticket goes to your catch-all company. The email becomes the description, and an internal note records the category.
- **Replies** with the ticket number and the form link, when there is one.
- **Marks the email read** only after both the ticket and the reply are done. A failed message stays unread, so the next run retries it.
- **Safe until set up:** until the mailbox, service board, catch-all company and priorities are all set, the run ends without reading any mail and lists what's missing.

## Works with

Microsoft 365 mail through the included **Microsoft Graph Mail Intake** extension, and ConnectWise PSA.

## What you need

- AutomationAI with the **ConnectWise** extension set up on your runner
- The **Microsoft Graph Mail Intake** extension from this folder, imported into AutomationAI
- An Entra app registration with the Microsoft Graph **application** permissions `Mail.Read`, `Mail.ReadWrite` (to mark mail read) and `Mail.Send` (to reply), with admin consent. Limit it to the intake mailbox with an Exchange Online **application access policy**.
- Runner Key Vault secrets: `MicrosoftGraphMailIntake-TenantID`, `MicrosoftGraphMailIntake-ClientID` and `MicrosoftGraphMailIntake-ClientSecret`
- The ConnectWise ids of the service board for new tickets, your catch-all company, and the priorities to use for low, medium and high
- The portal links of the forms you want to point people to, for example [Reset Password or MFA](../password-or-mfa-reset-form/) and [Onboard a New Employee](../new-employee-onboarding-form/)

## Set it up

1. **Download** [`microsoft-graph-mail-intake.yml`](https://github.com/cloudradial/Automations/blob/main/email-intake-prototype/microsoft-graph-mail-intake.yml) and import it under **Extensions**. Add the three secrets to your runner.
2. **Download** [`email-intake-prototype.yml`](https://github.com/cloudradial/Automations/blob/main/email-intake-prototype/email-intake-prototype.yml) and go to **Workflows > Import**.
3. Open the **Configure Intake** step and set `mailbox`, `maxPerRun`, `serviceBoardId`, `catchAllCompanyId`, the three `priorityIds` and the `formLinks`.
4. Click **Publish**, then **Deploy** to your runner.
5. Run it once with **Test draft**, approve the steps in the Inbox, and check the ticket and the reply.
6. Add a **Routine** every 5 minutes.

---

## Technical details

**Marketplace ID:** [AAI-00100](https://automations.cloudradial.com/marketplace/AAI-00100) | **Type:** Workflow (two PowerShell steps, two Agents, two AI Prompts) plus a custom extension | **Version:** 0.1.1

## How it works

```
Start -> Configure Intake -> Configured? -> List Unread Mail (Agent) -> Any Unread? -> Classify Requests -> Match Senders -> Create Tickets, Reply, Mark Read (Agent) -> Internal Note Summary -> End
                                       \-> End Not Configured                     \-> End Idle
```

## The extension

| Tool | What it does | Approval |
|---|---|---|
| `list_unread` | Unread Inbox messages with a short preview | No (read only) |
| `get_message` | One message, with the body as plain text | No (read only) |
| `mark_read` | Marks a message read | Yes |
| `reply` | Replies with plain text | Yes |

It has no delete, move or forward tools. It is set to **company only** (`companyOnly: true`), so its secrets are read per company. Change that setting if you run one intake mailbox for your whole MSP.

## Notes

- **0.1.1** adds the service board, catch-all company and priority settings. Before this, the agent had to look them up and could choose any board. In one test it also hit the 25-turn limit before creating a ticket. AutomationAI agents sometimes repeat calls that already worked, so fewer look-ups leave more room, but the limit can still be reached. A new **Match Senders** step finds each sender's ConnectWise contact, because the ConnectWise extension can't search contacts by email address.
- This is a prototype. On 2026-12-29, demo copies used one made-up email in place of the mailbox, with a ConnectWise sandbox. One created the ticket pictured above after it was approved. The 0.1.1 settings and Match Senders step then ran as far as the approval request, with the right board, company and priority, and that run was cancelled there. The contact search was also checked on its own against existing contacts. Not yet run: reading a real mailbox, creating a ticket for a matched contact, replying, and marking mail read.
- No Routine is included. Add one once a manual test run works.
