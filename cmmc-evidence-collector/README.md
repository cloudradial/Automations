# Collect CMMC Evidence from Microsoft 365 Every Month

Once a month, this automation reads a client's Microsoft Entra ID, Intune and Defender for Endpoint, maps what it finds to the CMMC Level 2 controls, and saves a dated evidence report in the client's CloudRadial Report Archive. When the assessor asks, the evidence history is already there, and your team gets an internal note listing the gaps.

## See it in action

**1. One AI agent collects the evidence, then a fixed step saves the report and the note.**

![The workflow in the AutomationAI designer: Prepare control list, the Collect evidence agent, then Save report and internal note](media/01-designer.png)

**2. The report lands in the client's Report Archive, one row per control.**

![A CMMC Level 2 evidence report in a client portal: a count of evidenced, partly evidenced and missing controls, then a table with each control, its status and the evidence found](media/02-report.png)

The report is from a demo client's portal and its evidence is made up; no Microsoft tenant was read for it.

## What happens

1. A Routine runs it for one client, once a month.
2. An AI agent reads the client's Microsoft estate: user accounts, admin role holders, sign-ins and MFA, managed devices, encryption, compliance policies, configuration profiles, Defender coverage, alerts and vulnerabilities. It only reads; it changes nothing.
3. Each control comes back as **evidenced**, **partly evidenced**, **a gap**, or **not checkable from Microsoft 365**, with the evidence behind it (counts, policy names and dates).
4. The report is saved in the client's Report Archive (Compliance > Reports, admins only) as "CMMC Level 2 evidence" and the month. A second run in the same month replaces it.
5. An internal note summary with the gaps goes on a PSA ticket you name, or on a new low-priority ticket.

## What it protects

- **Read-only.** The agent may only call tools that list or get records. It never changes a user, device or policy.
- **No made-up coverage.** A control is only "evidenced" when a record supports it. If a read fails or the tools can't show a control, it says so.
- **Previews first.** Until the run input says `"confirm": true`, nothing is written to the archive or the PSA; the run output shows the report.
- **No personal data in the report** beyond counts and up to five example devices or accounts per control.
- **Not a certification.** It gathers evidence for an assessor. It doesn't assess or certify CMMC compliance.

## Works with

- **Evidence from:** Microsoft Entra ID, Microsoft Intune and Microsoft Defender for Endpoint.
- **Report in:** the client's CloudRadial Report Archive.
- **PSA:** the note can go to ConnectWise PSA, Autotask, HaloPSA, Kaseya BMS, Syncro or Zendesk.

## What you need

- AutomationAI, with CloudRadial API keys on the runner
- The `microsoft-entra-id`, `microsoft-intune` and `microsoft-defender-endpoint` extensions connected for the client, with their read permissions
- For the note: your PSA connected on the runner

## Set it up

1. **Download** the files from the [release](https://github.com/cloudradial/Automations/releases/tag/cmmc-evidence-collector/v1.0.1).
2. Import `cmmc-evidence-collector.agent.yml` on **Agents > Custom > Import**.
3. Import `cmmc-evidence-collector.yml` on **Workflows > Import**, publish it and deploy it to your runner.
4. Run it once by hand for one client with `{"cloudradialCompanyId": 42}` and read the preview report in the run output.
5. Create one **Routine** per client that runs it monthly, with that client's Microsoft connection as the Routine's company and an input such as `{"cloudradialCompanyId": 42, "psaCompanyId": "1234", "createTicket": true, "confirm": true}`.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/cmmc-evidence-collector#technical-details) list the default controls, the run input and what was tested.

---

## Technical details

**Formerly:** CMMC Evidence Collector (agent only) | **Marketplace ID:** [AAI-00102](https://automations.cloudradial.com/marketplace/AAI-00102) | **Type:** Workflow plus agent | **Version:** 1.0.1 (agent 1.1.0)

## Files

Each version is published as a release, with this automation's `.yml` files attached. Download them from the [**release**](https://github.com/cloudradial/Automations/releases/tag/cmmc-evidence-collector/v1.0.1).

| What | Link |
|---|---|
| View `cmmc-evidence-collector.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/cmmc-evidence-collector/cmmc-evidence-collector.yml) |
| View `cmmc-evidence-collector.agent.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/cmmc-evidence-collector/cmmc-evidence-collector.agent.yml) |
| Download both files | [Release](https://github.com/cloudradial/Automations/releases/tag/cmmc-evidence-collector/v1.0.1) |
| All files in this automation | [cmmc-evidence-collector](https://github.com/cloudradial/Automations/tree/main/cmmc-evidence-collector) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/cmmc-evidence-collector) |

## How it works

| Step | Type | What it does |
|---|---|---|
| Prepare control list | PowerShell (`_shared/cloudradial.ps1`) | Takes the run's `controls`, or the default list below, and reads the client's name from CloudRadial. Writes nothing. |
| Collect evidence | Agent `cmmc-evidence-collector` | Read tools only (`entra_list_*`, `entra_get_*`, `intune_list_*`, `intune_get_*`, `mde_list_*`, `mde_get_*`). `autoApprove: false`, so any other tool call would wait for approval. |
| Save report and internal note | PowerShell (`_shared/cloudradial.ps1`, `_shared/psa.ps1`) | Builds the HTML report, then with `confirm: true` writes it with `Add-CrArchiveReport` (archive "CMMC Evidence", category Compliance) and the note with `Add-PsaNote -Marker "cmmc-evidence: company <id> <yyyy-MM>"`. |

## Default controls

The CMMC Level 2 controls (NIST SP 800-171 Rev. 2) that these Microsoft tools can give evidence for. Pass `controls` (ids, or objects with `controlId`, `title` and `hint`) to use your own list.

| Control | Evidence looked for |
|---|---|
| AC.L2-3.1.1 Authorized access | Entra enabled accounts and devices; Intune enrolled devices |
| AC.L2-3.1.5 Least privilege | Entra directory role holders |
| AC.L2-3.1.8 Unsuccessful logon attempts | Entra failed sign-ins; Intune passcode attempt settings |
| AC.L2-3.1.10 Session lock | Intune inactivity lock settings |
| IA.L2-3.5.3 Multifactor authentication | Entra sign-ins that satisfied MFA |
| IA.L2-3.5.7 Password complexity | Intune password and passcode requirements |
| CM.L2-3.4.1 Baseline configurations | Intune inventory and configuration profiles; Defender onboarded machines |
| CM.L2-3.4.2 Security configuration settings | Intune compliance policies and state |
| SC.L2-3.13.16 CUI at rest | Intune device encryption |
| SI.L2-3.14.1 Flaw remediation | Defender vulnerabilities; Intune OS versions |
| SI.L2-3.14.2 Malicious code protection | Defender onboarded machines and health |
| SI.L2-3.14.4 Update malicious code protection | Defender machine health and last seen |
| SI.L2-3.14.5 Periodic and real-time scans | Defender machine health and alerts |

The Microsoft extensions have no Conditional Access, authentication-method or audit-log-retention reads, so those parts of a control come back "not checkable".

## Run input

| Field | Required | Default | Meaning |
|---|---|---|---|
| `cloudradialCompanyId` | Yes | | The client's CloudRadial company id (for the name and the Report Archive). |
| `controls` | No | the list above | Control ids, or objects with `controlId`, `title` and `hint`. |
| `confirm` | No | `false` | `true` writes the report and the note; otherwise preview only. |
| `ticketId` | No | | Put the note on this PSA ticket. |
| `psaCompanyId` | No | | The client's PSA company id, for a new ticket. |
| `createTicket` | No | `false` | With `psaCompanyId`, open one low-priority ticket for the note. |
| `companyName` | No | from CloudRadial | Name shown in the report. |

## Tested

Preview run in a test tenant on 2026-12-11: all steps succeeded and nothing was written. The test runner had no Entra or Defender API secrets and no Intune read permission, so the agent marked all 13 controls "not checkable" with the reason, as designed, rather than guessing.

Sandbox run on 2026-12-29 with the agent step replaced by made-up evidence: with `confirm: true` the report was saved to a demo client's Report Archive, and a second run updated the same report instead of adding another. It also showed that long control titles pushed the evidence off the side of the page, fixed in 1.0.1.

Not yet tested: a run against a tenant with the three extensions connected, and the internal note in the PSA.
