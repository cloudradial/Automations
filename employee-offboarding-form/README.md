# Offboard a Departing Employee from a Portal Form

A manager submits one portal form when someone leaves. AutomationAI sets the auto-reply and forwarding, blocks sign-in, removes groups and licenses, and can retire the user's Intune devices. A technician approves every change in the Inbox before it runs.

## What your clients see in the portal

An **Employee offboarding** form: the departing user's email, their last day, an optional forwarding address and auto-reply message, and two choices: keep the mailbox as shared, and retire their devices.

## What happens behind the scenes

- **Refuses self-offboarding:** the requester can't offboard their own account.
- **Checks the account.** Nothing changes if the user isn't found or holds an admin directory role.
- **Sets the auto-reply and forwarding** if they were given.
- **Blocks sign-in and revokes every session.**
- **Removes the user from groups.**
- **Licenses:** if "keep as shared mailbox" is yes, licenses are kept, because no tool here converts a mailbox to shared. The note flags the conversion as a manual step to do before licenses are removed. Otherwise every license is removed.
- **Devices:** lists the user's Intune devices and retires them only if that was asked for. It never wipes.
- **Approval first:** every change waits in the AutomationAI Inbox until a technician approves it.
- **Adds an internal note to the ticket** summing up each step and what's left to do.

## Works with

Microsoft 365, Exchange Online and Microsoft Intune.

## What you need

- A UCP portal with **Actions** on your request forms
- AutomationAI with these extensions set up on your runner: **Microsoft 365**; an **Exchange Online** extension with the slug `microsoft-exchange` for forwarding; and **Microsoft Intune** for devices
- The client's Microsoft tenant ID saved on the company in CloudRadial
- To post the summary on the ticket: the `PSA-Type` secret (`connectwise`, `autotask`, `halopsa`, `kaseyabms`, `syncro` or `zendesk`) and your PSA's secrets in the runner Key Vault, with the same names as its catalog extension. Without them the run still finishes, and the summary stays in the run.

## Set it up

**Once, in AutomationAI:**

1. **Download** [`employee-offboarding-form.yml`](https://github.com/cloudradial/Automations/blob/main/employee-offboarding-form/employee-offboarding-form.yml).
2. Go to **Workflows > Import** and upload it.
3. Click **Publish**, then **Deploy** to your runner.

**In your UCP portal, add the Employee offboarding form** with these questions:

1. **Comment**, "Subject", default value `Employee offboarding`, ticked as the subject.
2. **Email**, "Departing employee", required. Field ID `departingUserEmail`. Leave the default value empty.
3. **Date**, "Last day". Field ID `lastDay`.
4. **Email**, "Forward their email to". Field ID `forwardTo`.
5. **Text**, "Automatic reply message". Field ID `autoReplyMessage`.
6. **Multiple choice dropdown**, "Keep the mailbox as a shared mailbox?", options `Yes,No`. Field ID `convertToShared`.
7. **Multiple choice dropdown**, "Retire their devices?", options `Yes,No`. Field ID `retireDevices`.
8. **Action**, "Offboard them", and pick **Employee Offboarding (UCP form)**.

**Test it.** Use a test account. Submit the form, approve each step in the AutomationAI Inbox, and check in Entra that the user shows **Sign-in blocked**.

---

## Technical details

**Marketplace ID:** Not listed | **Type:** Workflow (PowerShell reader, one Agent, one AI Prompt, PowerShell note writer) | **Version:** 0.2.1

## How it works

```
Start -> Read UCP Request -> Request Valid? -> Offboard Employee (Agent) -> Internal Note Summary -> Post Note to Ticket -> End
                                          \-> End Rejected
```

**Read UCP Request** (PowerShell) reads the answers by Field ID and the portal's `ticket`, `company` and `user` objects. It turns `convertToShared` and `retireDevices` into `yes` or `no`, accepting `true`, `yes` or `1` as yes. It sets `valid` to `no` if the departing email is missing or invalid, or matches the requester.

**Offboard Employee** (Agent, `autoApprove: false`) uses `microsoft-365`, `microsoft-exchange` and `microsoft-intune`. It returns `userFound`, `autoReply`, `forwarding`, `disabled`, `sessionsRevoked`, `groupsRemoved`, `licensesRemoved`, `sharedMailbox`, `devicesFound`, `devicesRetired` and `note`.

**Internal Note Summary** (AI Prompt) writes the note as `summary`. Its `maxTokens` is 1500 because reasoning models count their thinking against it; at 300 the note often came back empty.

**Post Note to Ticket** (PowerShell, `_shared/psa.ps1`) adds `summary` to the portal's PSA ticket (`ticket.id`) as an internal, technician-only note titled "Offboarding summary". The note ends with a `[employee-offboarding-form: ticket <id>]` marker, so a rerun for the same ticket finds it and doesn't add it twice. It never fails the run: with no ticket number, no summary, no PSA set up or a failed write, it returns `posted: false` and says why in `message`. Its output is `posted`, `status` (`written`, `already-present`, `skipped` or `failed`), `ticketId`, `message` and `warnings`.

## Notes

- Converting a mailbox to shared is a manual step for now.
- For a temporary absence, use [Employee Leave Handled Automatically](../employee-leave/) instead.
- Tested on 2026-12-10 in an AutomationAI test tenant: offboarding an account that does not exist ran end to end and changed nothing. The write steps have not yet been run against a test user.
- Tested on 2026-12-12 in an AutomationAI test tenant (ConnectWise staging): Post Note to Ticket added the summary to the request ticket as an internal note. A local strict-mode test covers a rerun (no second note), a request with no ticket number or summary, no PSA set up, and a failed write.
