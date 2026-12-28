# Fix Failing CloudRadial Policies on a Schedule: MFA, Defender Scans, Unwanted Software and Overdue Training

Every day, this automation reads a client's failing CloudRadial policies and fixes the ones it safely can: it adds users without MFA to your MFA group, starts overdue Defender scans, removes software that isn't allowed, and reminds people about overdue training. Anything it can't fix goes to your team in one internal note.

## See it in action

**AutomationAI reads the client's open exceptions, then hands each kind to its own agent.**

![The workflow in the AutomationAI designer: Read open policy exceptions, then the MFA, Defender scan, Unauthorized software and Training reminder remediators, then Internal note summary](media/01-designer.png)

## What happens

1. A Routine runs it for one client, once a day.
2. It reads the client's open policy exceptions in CloudRadial. Exceptions you've ignored or snoozed in the portal are left alone.
3. It hands each kind to its own agent:
   - **No MFA:** adds the user to the Entra security group your Conditional Access policy uses to require MFA.
   - **Defender scan overdue:** starts a Quick or Full scan in Defender for Endpoint, unless one is already running or ran in the last day.
   - **Software that isn't allowed:** runs your NinjaOne uninstall script on the device.
   - **Required training not done:** emails each person a short, friendly reminder (on Mondays only, unless you change it).
4. It writes one internal note summary with what was fixed, what was previewed and what needs a person. The note goes on a PSA ticket you name, or on a new low-priority ticket when something needs attention.

## What it protects

- **Starts in preview.** Out of the box the agents read everything and show you each change they would make, but change nothing.
- **Every change waits for your approval,** even after you go live.
- **It never guesses.** If a user, device, group or script isn't an exact match, it changes nothing for that item and says so in the note.
- **It never removes anything from a group, isolates a machine, reboots a device or enrolls anyone.**
- **One note per client per day.** A second run the same day doesn't add it twice.
- **One client per run,** so each client's Microsoft 365 and NinjaOne connection is only ever used for that client.

## Works with

- **CloudRadial policies:** Strong Authentication, Windows Defender Quick Scan, Windows Defender Full Scan, Application, Application Publisher and Courses Required.
- **Fixes through:** Microsoft Entra ID, Microsoft Defender for Endpoint, NinjaOne and Postmark. Leave out any you don't use; that kind is then just listed in the note.
- **PSA:** the note can go to ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro or Zendesk.

## What you need

- AutomationAI, with CloudRadial API keys on the runner
- The extensions for the fixes you want: `microsoft-entra-id`, `microsoft-defender-endpoint`, `ninjaone-rmm-readonly` with `ninjaone-rmm-management`, and `postmark`
- For MFA: an Entra security group that your Conditional Access policy requires MFA for
- For software: a NinjaOne script that uninstalls an application by name
- For the note: your PSA connected on the runner

## Set it up

1. **Download** the files from the [release](https://github.com/cloudradial/Automations/releases/tag/policy-remediation-sweep/v1.0.0).
2. Import the four agent files on **Agents > Custom > Import**.
3. Import `policy-remediation-sweep.yml` on **Workflows > Import**, publish it and deploy it to your runner.
4. Fill in the agent settings: your MFA group, your NinjaOne uninstall script, and (optionally) a Postmark template for the training reminder.
5. Create one **Routine** per client that runs the workflow daily with that client's CloudRadial company id, for example `{"cloudradialCompanyId": 42, "psaCompanyId": "1234", "createTicket": true}`, and set the Routine's company to that client.

**Test it.** Run it once by hand for one client and read the note in the run output. It lists what would change.

**Going live.** The agents stay in preview until you change their preview setting and import them again. The [technical details](https://github.com/cloudradial/Automations/tree/main/policy-remediation-sweep#dry-run-and-going-live) show exactly how.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/policy-remediation-sweep#technical-details) cover the run input, how each policy is read, and what was tested.

---

## Technical details

**Formerly:** Policy Remediator agents (MFA, Defender Scan, Unauthorized Software, Course Nudge) | **Marketplace ID:** [AAI-00101](https://automations.cloudradial.com/marketplace/AAI-00101) | **Type:** Workflow plus four agents | **Version:** 1.0.0 (agents 1.1.0)

## Files

Each version is published as a release, with this automation's `.yml` files attached. Download them from the [**release**](https://github.com/cloudradial/Automations/releases/tag/policy-remediation-sweep/v1.0.0).

| What | Link |
|---|---|
| View `policy-remediation-sweep.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/policy-remediation-sweep/policy-remediation-sweep.yml) |
| View `policy-remediator-mfa.agent.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/policy-remediation-sweep/policy-remediator-mfa.agent.yml) |
| View `policy-remediator-defender-scan.agent.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/policy-remediation-sweep/policy-remediator-defender-scan.agent.yml) |
| View `policy-remediator-unauthorized-software.agent.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/policy-remediation-sweep/policy-remediator-unauthorized-software.agent.yml) |
| View `policy-remediator-course-nudge.agent.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/policy-remediation-sweep/policy-remediator-course-nudge.agent.yml) |
| Download all files | [Release](https://github.com/cloudradial/Automations/releases/tag/policy-remediation-sweep/v1.0.0) |
| All files in this automation | [policy-remediation-sweep](https://github.com/cloudradial/Automations/tree/main/policy-remediation-sweep) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/policy-remediation-sweep) |

## How it works

| Step | Type | What it does |
|---|---|---|
| Read open policy exceptions | PowerShell (`_shared/cloudradial.ps1`) | Reads the client's policies from `/v2/odata/policy`, keeps the six it handles, and reads each one's exceptions from `GET /v2/policy/{id}/exception?companyId=`. Skips `isIgnored` and an `ignoreUntil` in the future. Writes nothing. |
| MFA remediator | Agent `policy-remediator-mfa` | Entra lookups, then `entra_add_group_member`. |
| Defender scan remediator | Agent `policy-remediator-defender-scan` | `mde_list_machines`, `mde_list_machine_actions`, then `mde_run_av_scan`. |
| Unauthorized software remediator | Agent `policy-remediator-unauthorized-software` | NinjaOne read-only lookups, then `ninja_run_script_on_device`. |
| Training reminder remediator | Agent `policy-remediator-course-nudge` | `postmark_send_email` or `postmark_send_with_template`, one email per person. |
| Internal note summary | PowerShell (`_shared/psa.ps1`) | Builds the note from the four results and writes it with `Add-PsaNote -Marker "policy-remediation-sweep: company <id> <date>"`. |

Every agent node has `autoApprove: false`. An agent with an empty list returns `nothing_to_do` without calling a tool.

**How exceptions are read** (checked against a live tenant on 2026-12-11):

| Policy (`policy` field) | Exception `description` | Sent to the agent |
|---|---|---|
| `UserStrongAuthentication`, `CoursesRequired` | `Name (email)` | name and email |
| `DefenderQuickScan`, `DefenderFullScan` | `DEVICE (User - DOMAIN\user)` | device name and scan type |
| `NotApplication`, `NotPublisher` | assumed the same as endpoint exceptions (not seen live) | device name, and the policy's `parameters` as the application name |

## Run input

| Field | Required | Default | Meaning |
|---|---|---|---|
| `cloudradialCompanyId` | Yes | | The client's CloudRadial company id. |
| `kinds` | No | all four | Any of `mfa`, `defender`, `software`, `course`. |
| `maxPerKind` | No | 25 | Most exceptions of each kind per run. |
| `softwareWeekday` | No | `Monday` | Day the software kind runs, or `any`. |
| `courseWeekday` | No | `Monday` | Day the training reminders go out, or `any`. |
| `ticketId` | No | | Put the note on this PSA ticket. |
| `psaCompanyId` | No | | The client's PSA company id, for a new ticket. |
| `createTicket` | No | `false` | With `psaCompanyId`, open one low-priority ticket when something was fixed, previewed, failed or needs a person. |

With neither `ticketId` nor `createTicket`, the note is only in the run output (`internalNote`).

## Agent settings

| Agent | Setting | Meaning |
|---|---|---|
| MFA | `mfaEnforcementGroup` (required) | Entra group name or id. Blank: nothing changes and every user is listed for a person. |
| Unauthorized software | `uninstallScriptName` (required) | NinjaOne script. Blank: nothing runs. |
| Unauthorized software | `scriptParameterName` | How the script takes the application name. Default `-ApplicationName`. |
| Course nudge | `emailTemplateAlias` | Postmark template alias. Blank sends a composed message. |
| Course nudge | `reminderSubject` | Subject for a composed message. |

## Dry run and going live

Each agent file ships with `dryRunDefault: true`. In dry run the agents do all their reads and show each write they *would* make (`would_add`, `would_scan`, `would_uninstall`, `would_send`), but change nothing. To go live for one kind, change that agent file to `dryRunDefault: false` and import it again on **Agents > Custom > Import**. Import is keyed on the slug, so it replaces the installed agent in place. Writes still wait for approval because every agent node has `autoApprove: false`. Keep the repo copies on `true`.

## Tested

Dry run in a test tenant on 2026-12-11 against a real client with live exceptions: the read step found one Strong Authentication, two Defender and two Courses Required exceptions. The MFA agent changed nothing because no group was set; the Defender agent stopped because the tenant had no Defender secrets; the training agent previewed two reminders and sent nothing; the note listed all of it. Not yet tested: a live write of any kind, the NinjaOne path (the client had no application exceptions), and the PSA note on a real ticket.

## Known gaps

- **Course names.** The Courses Required policy's `parameters` didn't match a course id in the one tenant checked, so reminders say "your required training" and the run warns.
- **Application exceptions.** The device name is read the same way as endpoint exceptions; this wasn't seen live.
- **Course nudge needs Postmark.** CloudRadial has no API for portal broadcasts and the Microsoft 365 extensions have no send-mail tool.
