# ConnectWise Board Types Setup

Give a ConnectWise service board a clean, standard list of ticket Types and Subtypes in one run, so your team and [Ticket Triage from Portal Forms](../ticket-triage-form/) categorize tickets the same way.

## See it in action

**1. Run the workflow with your board's name.**

![The ConnectWise Board Types Setup workflow in the AutomationAI designer, with one step: Set up board types and subtypes](media/01-designer.png)

**2. The standard Types are on the board in ConnectWise.**

![The board's Types list in ConnectWise, including Account & Access, Email, General, Hardware, Network, Phone, Printer, Security, Software and User Management](media/02-board-types.png)

**3. So are the Subtypes, each linked to its Type.**

![The first part of the board's Subtypes list in ConnectWise, including Computer or Laptop, Internet Down, Locked Out, MFA, Not Printing, Outlook and Password Reset](media/03-board-subtypes.png)

These pictures are from a ConnectWise sandbox. The board had been set up before, so this run found all 35 pairs in place and changed nothing. The other Types and Subtypes in the lists were the board's own, and they're left alone.

## What your clients see in the portal

Nothing. This is a one-time setup tool for your team.

## What happens behind the scenes

- **Adds 10 Types and 35 Type > Subtype pairs** that fit most service desks, for example Email > Outlook, Printer > Not Printing, Account & Access > Password Reset and Network > VPN or Remote Access.
- **Reuses what's there.** Types and Subtypes that already exist on the board are linked, not duplicated.
- **Never renames or deletes anything.**

## Works with

ConnectWise PSA.

## What you need

- AutomationAI, with ConnectWise connected
- The name of the board to set up

## Set it up

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/releases/tag/connectwise-board-types-setup/v1.0.0).
2. In AutomationAI, go to **Workflows > Import** and upload it. Click **Publish**, then **Deploy**.
3. Run it with your board's name:

```json
{"board": "Service Desk"}
```

4. Open the board in ConnectWise (**System > Setup Tables > Service Board > Types**) and check the list.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/connectwise-board-types-setup#technical-details) list every pair.

---

## Technical details

**Formerly:** Tool: ConnectWise Board Types Setup | **Marketplace ID:** AAI-00074 | **Type:** Workflow (one PowerShell step, no AI) | **Version:** 1.0.0

## Files

| What | Link |
|---|---|
| View `connectwise-board-types-setup.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/connectwise-board-types-setup/connectwise-board-types-setup.yml) |
| Download `connectwise-board-types-setup.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/connectwise-board-types-setup/v1.0.0) |
| Step sources and build script | [src/](https://github.com/cloudradial/Automations/tree/main/connectwise-board-types-setup/src) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/connectwise-board-types-setup) |

## The pairs

| Type | Subtypes |
|---|---|
| Account & Access | Password Reset, MFA, Locked Out, Permissions |
| Email | Outlook, Mailbox Access, Spam or Phishing, Shared Mailbox |
| Hardware | Computer or Laptop, Monitor or Peripheral, New Hardware Request |
| Network | Internet Down, Wi-Fi, VPN or Remote Access, Slow Performance |
| Phone | Desk Phone, Voicemail, Teams Calling |
| Printer | Replacement, Toner/Ink, Not Printing, Scanning |
| Security | Suspicious Email, Security Alert, Lost or Stolen Device |
| Software | Installation, Error or Crash, Licensing, Microsoft 365 Apps |
| User Management | New User, User Change, User Offboarding |
| General | Question, Training, Other |

Edit the `$plan` table in `src/setup.ps1` to change them, then run `node src/build.js`.

## How it works

The step finds the board by name, creates missing Types (category Reactive) and Subtypes, then links each Subtype to its Types by patching the Subtype's `typeAssociationIds`. It returns the board's final Type > Subtype list.

ConnectWise's automation host can redirect writes to plain http. The step calls the API host ConnectWise reports, and treats a redirect after a write as saved.

## Required runner Key Vault secrets

`CW-ApiUrl`, `CW-CompanyID`, `CW-PublicKey`, `CW-PrivateKey`, `CW-ClientId`.

## Notes

- **No preview yet.** The run writes as soon as it starts. A `confirm` flag (default false) is still to be added.
- Exported from the AutomationAI test tenant (tenant version 0.0.2) on 2026-11-12, then split into `src/` with tenant-specific names removed. Build with `node src/build.js`. A strict-mode test harness (`src/test.ps1`) is still to be written.

## Tested

Run against a demo board in the test tenant: 35 pairs created and linked.

Version 1.0.0 ran again on 2026-12-23 on a ConnectWise sandbox board that already had the standard list: 35 pairs found, 0 changes, no errors.
