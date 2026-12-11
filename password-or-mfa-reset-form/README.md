# Reset Password or MFA from a Portal Form

Users who are locked out, or who got a new phone, submit one portal form and pick Password, MFA or Both. AutomationAI resets their own Microsoft 365 account, and only theirs. A technician approves every change in the Inbox before it runs.

## What your clients see in the portal

A **Reset my password or MFA** form with one choice: Password, MFA or Both. The account is always the signed-in requester's, so nobody can reset someone else's account from this form.

## What happens behind the scenes

- **Reads the request:** the reset type from the form and the requester from the portal's own user record.
- **Checks the account** in Microsoft 365. Nothing changes if the user isn't found, is disabled, or holds an admin directory role.
- **Password or Both:** resets the password with "change at next sign-in", then revokes every session.
- **MFA or Both:** lists the user's authentication methods for the record, then resets MFA through CIPP.
- **Approval first:** every change waits in the AutomationAI Inbox until a technician approves it.
- **Writes an internal note summary** of what was requested, what ran and what's left for the technician. No password, Temporary Access Pass or one-time link is ever written to the output.

## Works with

Microsoft 365 (Entra ID) through the Microsoft 365 extension. MFA reset through a **CIPP Identity** extension (`cipp-identity`, tool `cipp_exec_reset_mfa`).

## What you need

- A UCP portal with **Actions** on your request forms
- AutomationAI with the **Microsoft 365** extension set up on your runner
- For MFA resets: a CIPP Identity extension with the slug `cipp-identity`. Without it, password resets still work and the MFA reset is reported as not done.
- The client's Microsoft tenant ID saved on the company in CloudRadial

## Set it up

**Once, in AutomationAI:**

1. **Download** [`password-or-mfa-reset-form.yml`](https://github.com/cloudradial/Automations/blob/main/password-or-mfa-reset-form/password-or-mfa-reset-form.yml).
2. Go to **Workflows > Import** and upload it.
3. Click **Publish**, then **Deploy** to your runner.

**In your UCP portal, add the Reset my password or MFA form** with these questions:

1. **Comment**, "Subject", default value `Reset my password or MFA`, ticked as the subject.
2. **Multiple choice dropdown**, "What do you need reset?", options `Password,MFA,Both`, required. Field ID `resetType`.
3. **Action**, "Reset it", and pick **Reset Password or MFA (UCP form)**.

**Test it.** Use a test account. Submit **Password**, approve the request in the AutomationAI Inbox, and check that the test user must change their password at next sign-in.

---

## Technical details

**Marketplace ID:** assigned on merge | **Type:** Workflow (PowerShell reader, one Agent, one AI Prompt) | **Version:** 0.1.0

## How it works

```
Start -> Read UCP Request -> Request Valid? -> Reset Password and/or MFA (Agent) -> Internal Note Summary -> End
                                          \-> End Rejected
```

**Read UCP Request** (PowerShell) reads the form answers at the top level of the payload by Field ID, plus the portal's `ticket`, `company` and `user` objects. Blank answers arrive as `null` and unresolved `@` tokens are cleared. It normalizes `resetType` to `Password`, `MFA` or `Both` and sets `valid` to `no` if the requester email or reset type is missing.

**Request Valid?** sends anything invalid to **End Rejected** without calling any tool.

**Reset Password and/or MFA** (Agent, `autoApprove: false`) uses `microsoft-365` and `cipp-identity` and returns `userFound`, `passwordReset`, `sessionsRevoked`, `mfaReset`, `authMethodCount` and `note`.

**Internal Note Summary** (AI Prompt) writes the note to the run output as `summary`. This version does not post the note to the PSA ticket.

## Inputs

| Input | From | What it does |
|---|---|---|
| `resetType` | the form | `Password`, `MFA` or `Both` (case does not matter) |
| `user.email`, `user.name` | the portal | The requester, who is always the target |
| `company.name`, `company.tenantId` | the portal | The client and its Microsoft tenant |
| `ticket.id`, `ticket.subject` | the portal | Used in the note |

## Notes

- Tested on 2026-12-10 in an AutomationAI test tenant: a request with no reset type ends at **End Rejected**, and a password reset for an account that does not exist changes nothing and writes the note. The password and MFA reset paths have not yet been run against a test user.
- The run record does not show the agent's individual tool calls, so the Microsoft 365 lookup was confirmed only by the agent's own result.
