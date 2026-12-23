# Let Users Reset Their Own MFA Safely

When a client loses their phone or authenticator app, they reset their own multi-factor authentication (MFA) from the portal in seconds. Built-in checks stop anyone resetting someone else's, an admin's, a disabled or an at-risk account.

## See it in action

**1. Someone who has lost their phone submits a short form.** It resets only the account they're signed in with.

![The MFA Reset portal form, which explains that the person will be signed out everywhere and asked to set up MFA again](media/01-portal-form.png)

**2. AutomationAI checks who is asking before it touches the account.**

![The workflow in the AutomationAI designer: Read the request, Check the requester and account, then Clear MFA and record it](media/02-designer.png)

**3. A request for someone else's account is refused, and your team is told.**

![The private note on the HaloPSA ticket: MFA reset denied, because the front desk asked to reset a different account. Nothing was changed](media/03-ticket-note.png)

This was a live run against a Microsoft 365 test account, started by hand with a demo ticket in a HaloPSA sandbox. It shows the refusal, so no sign-in methods were removed. The form wasn't submitted. Email domains are masked.

## What your clients see in the portal

**A short MFA reset form.** The client doesn't type whose account it is. The portal already knows who is signed in, and that's the account that gets reset.

**A simple confirmation.** They're told MFA was reset and to set it up again the next time they sign in. They're signed out everywhere. Their password doesn't change.

## What it protects

- **People can only reset their own MFA.** The signed-in portal user must be the account. This check is stricter than the password reset one, because clearing MFA is a bigger change. A form answer can't change who the requester is.
- **Admins are never reset this way.** Any account with an admin role, including through a group or an eligible role, goes through a technician.
- **Disabled and at-risk accounts are refused.** Clearing MFA on a compromised account would let an attacker add their own device.
- **The wrong client's tenant is refused.** Each company's request uses only that company's Microsoft 365 and PSA connection.
- **Details stay internal.** What was removed (phone numbers masked) and any one-time pass go only in an internal ticket note for your technicians. Refused requests get an internal note too, saying why.
- **Safe to run twice.** If the reset is already recorded on the ticket, a second run changes nothing.

## What happens behind the scenes

Every sign-in method except the password is removed: Microsoft Authenticator, phone, security keys and passkeys, email, code apps and Windows Hello. If a method can't be removed, such as a hardware token, it's left in place and the note tells your technician.

## Works with

Microsoft 365 (Entra ID), for the reset itself. The internal note goes on the ticket in ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro or Zendesk.

- **At-risk check:** needs Entra ID P2. Without it, that one check is skipped with a warning.

## What you need

- A UCP portal request form that can send a webhook
- AutomationAI, with Microsoft 365 connected and allowed to manage sign-in methods, read admin roles and sign users out
- Your PSA connected in AutomationAI, so the note reaches the ticket

## Set it up

**Once, in AutomationAI:**

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/releases/tag/mfa-reset/v1.1.0).
2. Go to **Workflows > Import** and upload it.
3. Turn on the webhook in **Properties**. AutomationAI gives you a URL and secret.
4. Click **Publish**, then **Deploy**.

If a client's Microsoft 365 connection is saved under that company rather than shared, set **Company** to that client on the check and reset steps, then publish and deploy. Do this again after every import.

**In your UCP portal:**

1. Create an **MFA Reset** request form. It needs no questions about whose account it is.
2. Under **Partner > Automations**, add a **Webhook** activity for that form, using the URL and secret from AutomationAI and the request body shown in the technical details.

**Optional:** you can also give the user a one-time Temporary Access Pass that lasts 60 minutes. The runner posts it only in the internal ticket note, never in the run output, so a technician can pass it on after checking who they're talking to. No pass is created if the ticket can't be reached. If the note can't be posted, the pass is emailed to the user's manager instead, and if that fails too it's deleted straight away. This needs the Temporary Access Pass policy turned on in Entra.

**Test it.** In AutomationAI, start with a practice run on a test account you own: it runs every check and lists what would be removed, without changing anything. Then do one real run on a spare test account.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/mfa-reset#technical-details) cover each safety check, the Microsoft permissions needed, the request body, and how to test it.

---

## Technical details

**Marketplace ID:** AAI-00045 | **Type:** Workflow (PowerShell steps, no AI) | **Version:** 1.1.0

## Files

Each version is published as a release, with `mfa-reset.yml` attached. Download it from the [**release**](https://github.com/cloudradial/Automations/releases/tag/mfa-reset/v1.1.0).

| What | Link |
|---|---|
| Download `mfa-reset.yml` | [Release](https://github.com/cloudradial/Automations/releases/tag/mfa-reset/v1.1.0) |
| View the current source | [`mfa-reset.yml`](https://github.com/cloudradial/Automations/blob/main/mfa-reset/mfa-reset.yml) |
| Step sources, build script and test harness | [src/](https://github.com/cloudradial/Automations/tree/main/mfa-reset/src) |
| All files in this automation | [mfa-reset](https://github.com/cloudradial/Automations/tree/main/mfa-reset) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/mfa-reset) |

## How it works

Three steps, no AI. It has the same shape as [Password Reset](../password-reset/), with a stricter ownership gate.

1. **Read the request.** Reads the submitter from the portal's trusted tokens (`@UserEmail` and `@UserOfficeId`), plus the account to reset. When no account is named, the account is the submitter's own. Accepts a flat body (portal form, ServiceAI Action, manual run) or the CloudRadial `{Ticket:{Questions}, Company}` shape. A value left as a literal `@token` counts as not given.

   **How the body arrives:** the same pattern as Password Reset. The step has a `trigger` parameter bound to `{{ nodes.trigger.output }}`, so a webhook run hands it `{trigger: <body>}` and the step unwraps it. A manual run's input without that wrapper is read as the body itself. Because the binding needs a value, a manual run must have non-empty input: use the first step's Test Input.
2. **Check the requester and the account.** Changes nothing. Every check fails closed (`status: rejected`):
   1. **Tenant.** If the portal sends `@CompanyTenantId`, it must be the Microsoft 365 tenant this runner's app signs in to.
   2. **Ownership.** The submitter must be the account. **When `@UserOfficeId` is sent, only an exact Entra object id match passes**, and a mismatch is refused even if the email matches. Only when it is blank (or a literal `@token`) does `@UserEmail` have to match the account's UPN, mail or an SMTP proxy address. This is stricter than Password Reset, which falls back to the email match on an id mismatch, because clearing MFA is the higher-risk change. These tokens come from the signed-in portal session, and a form answer can't override them. With neither token present, the request is refused.
   3. **Disabled.** A disabled account isn't reset (it may be offboarding or on hold).
   4. **Admin roles.** The account must hold no Entra directory role: not directly, not through a role-assignable group, and not as an eligible (PIM) assignment. Admins go through a technician.
   5. **Risk.** An account Identity Protection marks as at risk, compromised or high risk isn't reset, because clearing MFA would let an attacker enroll their own device. When the tenant or the app can't read risk (no Entra ID P2, or no permission), this check is skipped with a warning.
3. **Clear MFA and record it.** Removes **every registered sign-in method except the password**: Microsoft Authenticator, phone, FIDO2 security keys and passkeys, email, software OATH codes, Windows Hello for Business, macOS platform credentials, and any existing Temporary Access Pass. The password is never changed. If Graph refuses a method on the first try (it can refuse the default method while others remain), it tries once more. Then it signs the user out of every session, so they re-enroll at their next sign-in.
   - **`issue_tap: true`:** also creates a **one-time Temporary Access Pass that lasts 60 minutes** and puts it **only** in the internal note this step posts to the ticket (never in the run output, which is kept in the AutomationAI tenant), so a technician can relay it after verifying the user (for example by calling a number already on file). The Temporary Access Pass policy must be on. If it isn't, the reset still completes and the note says how to turn it on. No pass is created when the ticket can't be reached (no PSA, no ticket id, or another company's ticket), and if the note with the pass can't be posted, the pass is emailed to the user's manager in Microsoft 365 (from the mailbox in the optional `MfaReset-NotifySender` secret; `PasswordReset-NotifySender` and `Onboarding-NotifySender` also work). If there's no mailbox to send from, no manager with a mailbox, or the email fails, the pass is deleted and the note says so.
   - **Ticket note:** the method detail (phone numbers masked to the last four digits), anything that couldn't be removed, and any Temporary Access Pass go **only in an internal note** on the ticket, written through the shared six-PSA adapter (ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro, Zendesk). A rejected request gets an internal note too, saying why. With `psaCompanyId` set, the note is written only if the ticket belongs to that company.
   - **Public note:** generic. It says MFA was reset and to set it up again at the next sign-in. It never lists methods and never holds the pass. It is returned in the output for the portal to show; the workflow writes no client-visible note to the ticket.
   - **Safe to retry.** The internal note ends with `[mfa-reset: <ticket id>]` (a refused request with `[mfa-reset-request: <ticket id>]`), written with the shared `Add-PsaNote -Marker`. The marker holds only the ticket id, never the account or the pass. Before removing anything, the step reads the ticket's notes; if the marker is already there (ServiceAI **Retry** in Action Runs, or the same request run twice), it changes nothing, creates no second pass (which would replace the one a technician is relaying), adds no note and returns `status: success` with `category: already-done`. If the notes can't be read, it stops with `category: psa-error` before changing anything.

A method type the workflow can't remove (for example a hardware OATH token) is left in place, and the run ends `incomplete` with the method named in the internal note for a technician.

### No confirm step, but a dry run

Most write automations take `confirm` and preview by default. This one doesn't, on purpose: a user resetting their own MFA is the same person approving it, and the ownership gate already proves that, so it matches Password Reset. Instead, **`dry_run: true` runs every check and lists what would be removed without removing anything**. A dry run makes no Graph change, creates no pass, signs nobody out and writes no ticket note. It returns `status: pending_confirmation` with the would-remove list in `internal_note`. Use it for the first test in any tenant.

## Download & import

**Download the workflow** from the [releases page](https://github.com/cloudradial/Automations/releases/tag/mfa-reset/v1.1.0). The versioned `mfa-reset.yml` is attached to each release.

Then in AutomationAI: **Workflows → Import**, upload the `.yml`, add the [required secrets](#required-runner-key-vault-secrets) to the runner of the company it serves, enable the webhook in **Properties**, then **Publish** and **Deploy**. Full steps are under [Import & test](#import--test).

The workflow is **per company**: it reads the running company's Microsoft 365 and PSA secrets, and never writes one client's details into another client's ticket.

## Required runner Key Vault secrets

By name only. Use the same names as the catalog extensions, so one set serves both.

| Secret | For |
|---|---|
| `M365-TenantId`, `M365-ClientId`, `M365-ClientSecret` | Microsoft Graph sign-in (the `Entra-*` and `Graph-*` names also work) |
| `PSA-Type` | `connectwise`, `autotask`, `halopsa`, `kaseyabms`, `syncro` or `zendesk` (a `psa` input overrides it). Without it, the note is only in the run output. |
| ConnectWise: `CW-ApiUrl`, `CW-CompanyID`, `CW-PublicKey`, `CW-PrivateKey`, `CW-ClientId` | |
| Autotask: `Autotask-ApiUrl`, `Autotask-ApiIntegrationCode`, `Autotask-Username`, `Autotask-Secret` | Optional: `Autotask-NotePublishId`, `Autotask-NoteTypeId` |
| HaloPSA: `Halo-ApiUrl`, `Halo-ClientId`, `Halo-ClientSecret` | Optional: `Halo-NoteOutcomeId` |
| Kaseya BMS: `KaseyaBMS-ApiUrl`, `KaseyaBMS-Username`, `KaseyaBMS-Password`, `KaseyaBMS-CompanyName`, `KaseyaBMS-NoteTypeId` | |
| Syncro: `Syncro-ApiUrl`, `Syncro-ApiKey` | |
| Zendesk: `Zendesk-BaseUrl`, `Zendesk-Email`, `Zendesk-ApiToken` | |
| `MfaReset-NotifySender` (optional) | A mailbox to email the Temporary Access Pass to the user's manager from, when the ticket note can't be posted. Without it, such a pass is deleted. |

### Microsoft 365 secrets stored per company

Sometimes a client's Microsoft 365 secrets (`M365-TenantID`, `M365-ClientID` and `M365-ClientSecret`) are saved under the company in AutomationAI (**Companies**, policy *Require company*) instead of in the runner vault. In that case, open the workflow in the designer and set **Company** to that client on these steps: **Check the requester and account** and **Clear MFA and record it**. Then publish and deploy.

- **Set it again after every import.** Importing a workflow clears the step Company setting, because the `.yml` doesn't carry it.
- **Without it,** the steps use the runner's shared secrets, so they sign in to the wrong tenant or fail.

## Required Graph permissions

Add these application permissions to the Microsoft 365 app registration you already use (the one in the `M365-*` secrets), then grant admin consent. They add to what the app already has, so leave its existing permissions in place.

| Permission | Why |
|---|---|
| `UserAuthenticationMethod.ReadWrite.All` | List and remove the user's sign-in methods, and create the Temporary Access Pass. |
| `User.Read.All` | Find the account and read its addresses and enabled state. |
| `RoleManagement.Read.Directory` | Check direct, group-based and eligible (PIM) admin roles. |
| `User.RevokeSessions.All` | Sign the user out everywhere after the reset (`User.ReadWrite.All` also works). |
| `Mail.Send` (optional) | Email the Temporary Access Pass to the user's manager when the ticket note can't be posted. Only with `MfaReset-NotifySender`. |
| `IdentityRiskyUser.Read.All` (optional) | The at-risk check. Needs Entra ID P2. Without it, the check is skipped with a warning. |

**For `issue_tap`:** turn on the **Temporary Access Pass** policy (Entra admin center > Protection > Authentication methods > Policies) for the users it serves, and allow one-time passes of 60 minutes.

When a required permission is missing, the step stops before changing anything with a plain sentence naming it, for example "The app registration needs the RoleManagement.Read.Directory application permission, with admin consent." A missing `User.RevokeSessions.All` is found only after the methods are removed, so that run ends `incomplete` with the same sentence in its warnings and internal note.

## Inputs

| Field | Required | Meaning |
|---|---|---|
| `submittedByUpn` | Yes (or `userOfficeId`) | **Map it to `@UserEmail`.** The signed-in submitter. Never a form question. |
| `userOfficeId` | Recommended | **Map it to `@UserOfficeId`.** The submitter's Entra object id. When sent, it must equal the account's object id exactly; the email match is used only when it is blank. |
| `userPrincipalName` | No | The account to reset. Blank means the submitter's own account, which is the usual case. |
| `companyTenantId` | Recommended | `@CompanyTenantId`. When set, the run is refused unless it matches this runner's Microsoft 365 tenant. |
| `ticketId` | Recommended | `@TicketId`. The ticket that gets the internal note. |
| `psaCompanyId` | No | `@CompanyPsaId`. When set, the note is written only if the ticket belongs to this company. |
| `psa` | No | Overrides the `PSA-Type` secret. |
| `issue_tap` | No (default `false`) | `true` creates a one-time, 60-minute Temporary Access Pass, posted in the internal ticket note only (never in the run output). Needs a reachable ticket. |
| `dry_run` | No (default `false`) | `true` runs every check and lists what would be removed, and changes nothing. |
| `revokeSessions` | No (default `true`) | `false` skips signing the user out. |

**Portal form webhook body** (Partner > Automations, Webhook activity, absolute URL, method POST, content type `application/json`, header `{"X-Crauto-Webhook-Secret": "<secret>"}`):

```json
{
  "submittedByUpn": "@UserEmail",
  "userOfficeId": "@UserOfficeId",
  "companyTenantId": "@CompanyTenantId",
  "ticketId": "@TicketId",
  "psaCompanyId": "@CompanyPsaId",
  "issue_tap": "false"
}
```

The form itself needs no questions about whose account it is. Don't add a question with a Field ID that matches a predefined token.

## Output

`status` (`success`, `rejected`, `incomplete`, `error`, or `pending_confirmation` for a dry run), `message`, `public_note` (safe to show the user), `internal_note` (the full detail, without the pass), `chatReply`, `ticket_id`, `user_id`, `upn`, `dry_run`, `category` (why a request was refused: `tenant-scope`, `resolution`, `identity-unverified`, `identity-mismatch`, `disabled`, `privilege` or `risk`; `already-done` for a rerun that found the reset recorded on the ticket; `graph-error` or `psa-error` for an error), `methods_found`, `methods_removed`, `methods_not_removed`, `sessions_revoked`, `tap_issued`, `tap_emailed_to` (the manager the pass was emailed to, when the ticket note failed), `note_written`, `actions`, `warnings` and `audit`. The Temporary Access Pass is never in the output, `internal_note` included: only the ticket note holds it, and `internal_note` says where it is.

## Proven live

On 2026-12-22, 1.1.0 ran against a Microsoft 365 test account and an Autotask sandbox:

- **A refusal.** A request for a different account returned `rejected` with `identity-mismatch`, and added one internal note to the Autotask ticket. On 2026-12-23 the same request was refused the same way with a HaloPSA sandbox ticket.
- **A dry run.** The account's own request passed every check. The account had no sign-in methods beyond its password, so there was nothing to list. The tenant has no Entra ID P2, so the risk check was skipped with a warning.

**Not yet proven live:** removing sign-in methods, signing the user out, and the Temporary Access Pass.

## Import & test

1. Import `mfa-reset.yml`, add the secrets above to the company's runner vault, then **Publish** and **Deploy** to that runner.
2. **Dry run first.** In **Run**, use the first step's Test Input with `submittedByUpn` set to a test account you own and `dry_run: true`. Expect `status: pending_confirmation` and the would-remove list in `internal_note`. Nothing changes.
3. **Check a refusal.** Set `userPrincipalName` to a different account and run again. Expect `status: rejected`, `category: identity-mismatch`.
4. **Live run.** On a disposable test account with an authenticator registered, run with `dry_run: false` (and `issue_tap: true` if the policy is on) and a `ticketId`. Expect `status: success`, the methods gone in Entra, and an internal note on the ticket.
5. **Wire the trigger.** Enable the webhook in **Properties** (AutomationAI issues the URL and secret), redeploy, and point the portal form's Webhook activity at it with the body above.

> Webhook secrets are stripped from this export, so the portal issues a new URL and secret on import. A live run removes that account's MFA methods and signs it out, so test on a disposable account. The step logic lives in `src/`: edit `parse.ps1`, `verify.ps1` or `reset.ps1`, run `node src/build.js`, then `pwsh -NoProfile -File src/test.ps1` (strict mode, mocked Graph and PSAs). Never edit the `.yml` by hand.
