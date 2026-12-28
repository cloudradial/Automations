# CloudRadial Automations

Importable **CloudRadial AutomationAI** automations, plus the CloudRadial AI plugins. Each top-level automation folder holds `.yml` definitions you import into AutomationAI, where they run on your **runner**, with a README that covers what it does, what to install, its secrets and inputs, and how to test it.

Extensions aren't kept here. AutomationAI ships them as default (catalog) extensions, and updates go to the AutomationAI team to publish.

## Folders

| Folder | What it is |
|---|---|
| Each automation folder (listed below) | One AutomationAI automation |
| [`_shared/`](_shared/) | PowerShell libraries pasted into the workflows at build time (for maintainers; nothing to import) |
| [`cowork-plugin/`](cowork-plugin/) | CloudRadial UCP plugin for Claude (Cowork, Claude Desktop, Claude Code): source, skills and build |
| [`codex-plugin/`](codex-plugin/) | The same CloudRadial UCP plugin packaged for ChatGPT Codex (the file also installs in Claude) |
| [`legacy-scripts/`](legacy-scripts/) | The original standalone PowerShell scripts, kept for reference. Most are replaced by an automation below. |

## What's in an automation folder

| File | What it is | Where it imports |
|---|---|---|
| `*.yml` (`automationsWorkflow`) | A workflow: the trigger, the steps, and any Agent nodes with their goals. This is what runs. | **Workflows → Import** |
| `*.agent.yml` (`automationsAgent`) | An agent: the system prompt, tools and guardrails a workflow's Agent node calls by slug. An agent runs from a workflow that gives it a goal. | **Agents → Custom → Import** (keyed on the slug, so re-importing replaces it) |
| `knowledge/*.md` | Example standards an agent is grounded on. Edit them, upload them to **Knowledge**, then turn on **Ground on knowledge** on the Agent node. | **Knowledge** |
| `*.md` (other) | Reference material, such as a form-to-webhook field map. | Not imported |
| `src/` | Build source and test harnesses for maintainers. Not imported. | Not imported |

## Automations

| Folder | What it does | Type | Marketplace |
|---|---|---|---|
| [`add-cc-to-ticket/`](add-cc-to-ticket/) | Let Users Add Colleagues to Ticket Updates | Workflow (one PowerShell step, no AI) | [AAI-00038](https://automations.cloudradial.com/marketplace/AAI-00038) |
| [`add-companies-to-portal/`](add-companies-to-portal/) | Add Many Client Companies at Once | Workflow (runs the CloudRadial UCP Assistant agent) | [AAI-00002](https://automations.cloudradial.com/marketplace/AAI-00002) |
| [`auto-categorize-ticket/`](auto-categorize-ticket/) | Categorize New Tickets Automatically | Workflow (PowerShell steps plus one AI Prompt step) | [AAI-00057](https://automations.cloudradial.com/marketplace/AAI-00057) |
| [`auto-close-resolved/`](auto-close-resolved/) | Close Resolved Tickets Automatically After a Final Notice | Workflow (PowerShell, no AI, runs on a schedule) | [AAI-00063](https://automations.cloudradial.com/marketplace/AAI-00063) |
| [`auto-escalation/`](auto-escalation/) | Escalate Forgotten Tickets Before They Breach | Workflow (PowerShell steps, no AI), run every 15 minutes by a Routine | [AAI-00062](https://automations.cloudradial.com/marketplace/AAI-00062) |
| [`autotask-time-entry-proofreader/`](autotask-time-entry-proofreader/) | Clean Up Time Entry Notes Before They Reach an Invoice | Pulsar (custom agent plus a goal workflow) | [AAI-00089](https://automations.cloudradial.com/marketplace/AAI-00089) |
| [`bulk-create-kb-articles/`](bulk-create-kb-articles/) | Add Many KB Articles at Once | Workflow (runs the CloudRadial UCP Assistant agent) | [AAI-00025](https://automations.cloudradial.com/marketplace/AAI-00025) |
| [`bulk-create-training-courses/`](bulk-create-training-courses/) | Add Many Training Courses at Once | Workflow (runs the CloudRadial UCP Reporting agent) | [AAI-00026](https://automations.cloudradial.com/marketplace/AAI-00026) |
| [`certificate-expiration-report/`](certificate-expiration-report/) | Renew SSL Certificates Before Browsers Warn | Workflow | [AAI-00024](https://automations.cloudradial.com/marketplace/AAI-00024) |
| [`client-health/`](client-health/) | Spot Unhappy Clients Before They Leave | Pulsar (custom agent per PSA, plus a goal workflow to run it by hand) | [AAI-00093](https://automations.cloudradial.com/marketplace/AAI-00093) |
| [`client-onboarding-offboarding-forms/`](client-onboarding-offboarding-forms/) | Build a Client's Onboarding and Offboarding Forms From Their Own Tickets | Workflow plus agent | [AAI-00105](https://automations.cloudradial.com/marketplace/AAI-00105) |
| [`client-value-review/`](client-value-review/) | Client Value Review | Workflow (PowerShell, no AI) | [AAI-00071](https://automations.cloudradial.com/marketplace/AAI-00071) |
| [`cloudradial-ucp/`](cloudradial-ucp/) | Run Portal Admin Tasks by Asking | Agent + workflow (PowerShell, no AI) | [AAI-00031](https://automations.cloudradial.com/marketplace/AAI-00031) |
| [`cloudradial-ucp-reporting/`](cloudradial-ucp-reporting/) | Report on Devices, Compliance and Training by Asking | Agent | Not listed |
| [`cmmc-evidence-collector/`](cmmc-evidence-collector/) | Collect CMMC Evidence from Microsoft 365 Every Month | Workflow (run monthly by a Routine) plus agent | [AAI-00102](https://automations.cloudradial.com/marketplace/AAI-00102) |
| [`connectwise-board-types-setup/`](connectwise-board-types-setup/) | ConnectWise Board Types Setup | Workflow (one PowerShell step, no AI) | [AAI-00074](https://automations.cloudradial.com/marketplace/AAI-00074) |
| [`create-halo-ticket-from-template/`](create-halo-ticket-from-template/) | Create a Halo Ticket from a Template | Workflow (one PowerShell step, no AI) | [AAI-00080](https://automations.cloudradial.com/marketplace/AAI-00080) |
| [`deliver-result/`](deliver-result/) | Send Automation Results Wherever Your Team Works | Workflow (PowerShell) + Agent | [AAI-00039](https://automations.cloudradial.com/marketplace/AAI-00039) |
| [`device-health-dashboard/`](device-health-dashboard/) | Device Health Dashboard from Datto RMM | Workflow (one PowerShell step, no AI) plus a 4-widget dashboard | [AAI-00086](https://automations.cloudradial.com/marketplace/AAI-00086) |
| [`dispatch-queue/`](dispatch-queue/) | Dispatch Queue: Every Technician's Next Best Ticket | Pulsar (custom agent per PSA, plus a goal workflow) | [AAI-00079](https://automations.cloudradial.com/marketplace/AAI-00079) |
| [`domain-consistency-hub/`](domain-consistency-hub/) | Keep a Client's Domains the Same in Your PSA, CloudRadial and IT Glue or Hudu | Workflow (run monthly by a Routine) plus agent | [AAI-00104](https://automations.cloudradial.com/marketplace/AAI-00104) |
| [`domain-expiration-report/`](domain-expiration-report/) | Never Let a Client Domain Expire | Workflow | [AAI-00023](https://automations.cloudradial.com/marketplace/AAI-00023) |
| [`email-intake-prototype/`](email-intake-prototype/) | Email Intake Prototype: Turn Support Emails into Tickets and Point People to the Right Form | Workflow (PowerShell, two agent steps, two AI Prompt steps) plus a custom extension | [AAI-00100](https://automations.cloudradial.com/marketplace/AAI-00100) |
| [`employee-leave/`](employee-leave/) | Employee Leave Handled Automatically | Workflow (one PowerShell step, no AI), plus a daily Routine | [AAI-00085](https://automations.cloudradial.com/marketplace/AAI-00085) |
| [`employee-offboarding-form/`](employee-offboarding-form/) | Offboard a Departing Employee from a Portal Form | Workflow (PowerShell plus agent steps) | Not listed |
| [`endpoint-lifecycle-manager/`](endpoint-lifecycle-manager/) | Keep Every Client's Hardware Refresh Plan Current | Workflow (an optional AI agent version is included) | [AAI-00021](https://automations.cloudradial.com/marketplace/AAI-00021) |
| [`endpoint-names-token/`](endpoint-names-token/) | Let Users Pick Their Computer on Portal Forms | Workflow | [AAI-00005](https://automations.cloudradial.com/marketplace/AAI-00005) |
| [`escalation-handoff-summary/`](escalation-handoff-summary/) | Hand Off Escalated Tickets Without Rereading the Whole History | Workflow (PowerShell steps plus one AI Prompt step) | [AAI-00075](https://automations.cloudradial.com/marketplace/AAI-00075) |
| [`feedback-csat-report/`](feedback-csat-report/) | See Each Client's Satisfaction Score in Their Planner | Workflow | [AAI-00022](https://automations.cloudradial.com/marketplace/AAI-00022) |
| [`first-30-days/`](first-30-days/) | Give a New Client a Strong First Week in One Run | Workflow (PowerShell) | [AAI-00076](https://automations.cloudradial.com/marketplace/AAI-00076) |
| [`frustrated-client-alert/`](frustrated-client-alert/) | Catch Frustrated Clients Before They Escalate | Workflow (PowerShell steps plus one AI Prompt step) | [AAI-00077](https://automations.cloudradial.com/marketplace/AAI-00077) |
| [`halo-template-migration/`](halo-template-migration/) | Move HaloPSA Ticket Templates into CloudRadial Request Forms | Workflow (PowerShell steps plus one AI Prompt step) | [AAI-00081](https://automations.cloudradial.com/marketplace/AAI-00081) |
| [`hardware-order/`](hardware-order/) | Order Computer Hardware | Workflow (PowerShell steps and two agent steps) | [AAI-00096](https://automations.cloudradial.com/marketplace/AAI-00096) |
| [`import-service-catalog/`](import-service-catalog/) | Load Your Request Forms into Any Portal | Workflow (runs the CloudRadial UCP Assistant agent) | [AAI-00003](https://automations.cloudradial.com/marketplace/AAI-00003) |
| [`intune-fix-my-device/`](intune-fix-my-device/) | Fix My Device: Intune Sync, Lock or Passcode Reset from a Portal Form | Workflow (PowerShell, one agent step, one AI Prompt step) | [AAI-00098](https://automations.cloudradial.com/marketplace/AAI-00098) |
| [`intune-lost-or-stolen-device/`](intune-lost-or-stolen-device/) | Lost or Stolen Device: Intune Lock, Retire or Wipe from a Portal Form | Workflow (PowerShell, one agent step, one AI Prompt step) | [AAI-00099](https://automations.cloudradial.com/marketplace/AAI-00099) |
| [`invoice-context/`](invoice-context/) | Answer Invoice Questions with the Billing Context Already on the Ticket | Workflow (PowerShell steps plus one AI Prompt step) | [AAI-00055](https://automations.cloudradial.com/marketplace/AAI-00055) |
| [`itglue-to-flexible-assets/`](itglue-to-flexible-assets/) | Bring IT Glue Documentation into the Portal | Workflow (runs the CloudRadial UCP Reporting agent) | [AAI-00004](https://automations.cloudradial.com/marketplace/AAI-00004) |
| [`kb-draft-from-resolution/`](kb-draft-from-resolution/) | Turn Resolved Tickets into Knowledge Base Drafts | Workflow (PowerShell steps plus one AI Prompt step) | Not listed |
| [`knowbe4/`](knowbe4/) | Chase Overdue Security Training Automatically | Workflow | [AAI-00029](https://automations.cloudradial.com/marketplace/AAI-00029) |
| [`license-reclamation/`](license-reclamation/) | Find Unused Microsoft 365 Licences and Show the Monthly Saving | Workflow (PowerShell, no AI, read-only in Microsoft 365) | [AAI-00048](https://automations.cloudradial.com/marketplace/AAI-00048) |
| [`mailbox-group-access/`](mailbox-group-access/) | Give People Mailbox and Group Access Once It's Approved | Workflow (PowerShell, no AI) | [AAI-00067](https://automations.cloudradial.com/marketplace/AAI-00067) |
| [`mfa-reset/`](mfa-reset/) | Let Users Reset Their Own MFA Safely | Workflow (PowerShell steps, no AI) | [AAI-00045](https://automations.cloudradial.com/marketplace/AAI-00045) |
| [`microsoft-security-assessment/`](microsoft-security-assessment/) | Turn a Microsoft 365 Security Review into a Client Assessment | Workflow (PowerShell, no AI) | Not listed |
| [`microsoft-tenant-review/`](microsoft-tenant-review/) | Microsoft Tenant Review | Workflow (PowerShell, no AI) | [AAI-00070](https://automations.cloudradial.com/marketplace/AAI-00070) |
| [`new-client-onboarding/`](new-client-onboarding/) | Onboard a New Client in CloudRadial, the PSA and Microsoft 365 | Workflow (run by hand, MSP-wide) | Not listed |
| [`new-client-onboarding-form/`](new-client-onboarding-form/) | Onboard a New Client from One Form | Workflow (PowerShell plus one agent step) | [AAI-00069](https://automations.cloudradial.com/marketplace/AAI-00069) |
| [`new-employee-onboarding-form/`](new-employee-onboarding-form/) | Onboard a New Employee from a Portal Form | Workflow (PowerShell plus agent steps) | Not listed |
| [`new-user-onboarding/`](new-user-onboarding/) | Get New Hires Ready for Day One | Agent + Workflow | [AAI-00040](https://automations.cloudradial.com/marketplace/AAI-00040) |
| [`offline-device-sweep/`](offline-device-sweep/) | Ticket Devices That Have Dropped Off the RMM | Workflow (PowerShell, no AI, runs on a schedule) | [AAI-00066](https://automations.cloudradial.com/marketplace/AAI-00066) |
| [`onboard-users-to-portal/`](onboard-users-to-portal/) | Onboard Many Portal Users at Once | Workflow (runs the CloudRadial UCP Assistant agent) | [AAI-00006](https://automations.cloudradial.com/marketplace/AAI-00006) |
| [`outage-broadcast/`](outage-broadcast/) | Tell Every Affected Client About an Outage in One Step | Workflow (PowerShell steps, no AI) | [AAI-00061](https://automations.cloudradial.com/marketplace/AAI-00061) |
| [`password-expiry-reminder/`](password-expiry-reminder/) | Remind People Before Their Microsoft 365 Password Expires | Workflow (PowerShell, no AI, runs on a schedule) | [AAI-00090](https://automations.cloudradial.com/marketplace/AAI-00090) |
| [`password-or-mfa-reset-form/`](password-or-mfa-reset-form/) | Reset Password or MFA from a Portal Form | Workflow (PowerShell plus agent steps) | Not listed |
| [`password-reset/`](password-reset/) | Let Users Reset Their Own Password Safely | Workflow | [AAI-00027](https://automations.cloudradial.com/marketplace/AAI-00027) |
| [`password-reset-triage/`](password-reset-triage/) | Resolve Password Reset Tickets Automatically | Workflow (ServiceAI Triage Action) | [AAI-00028](https://automations.cloudradial.com/marketplace/AAI-00028) |
| [`patch-compliance/`](patch-compliance/) | Show Every Client's Patch Compliance in Their Planner | Workflow | [AAI-00035](https://automations.cloudradial.com/marketplace/AAI-00035) |
| [`phishing-report-triage/`](phishing-report-triage/) | Triage Reported Phishing Emails into a Ticket with the Evidence | Workflow (PowerShell steps plus one AI Prompt step) | [AAI-00044](https://automations.cloudradial.com/marketplace/AAI-00044) |
| [`policy-remediation-sweep/`](policy-remediation-sweep/) | Fix Failing CloudRadial Policies on a Schedule: MFA, Defender Scans, Unwanted Software and Overdue Training | Workflow (run daily by a Routine) plus four agents | [AAI-00101](https://automations.cloudradial.com/marketplace/AAI-00101) |
| [`portal-lookup/`](portal-lookup/) | Walk Into Every Client Call Prepared | Workflow (PowerShell, no AI, read-only) | [AAI-00014](https://automations.cloudradial.com/marketplace/AAI-00014) |
| [`post-close-feedback/`](post-close-feedback/) | Ask Every Requester How It Went, and Hear About Bad Scores the Same Day | Workflow (PowerShell steps, no AI) | [AAI-00056](https://automations.cloudradial.com/marketplace/AAI-00056) |
| [`priority-scoring/`](priority-scoring/) | Raise Ticket Priority to Match Its Real Impact | Workflow (PowerShell steps, no AI) | [AAI-00058](https://automations.cloudradial.com/marketplace/AAI-00058) |
| [`prospect-portal-setup/`](prospect-portal-setup/) | Set Up a Prospect in the Portal | Workflow (PowerShell, no AI) | [AAI-00092](https://automations.cloudradial.com/marketplace/AAI-00092) |
| [`psa-hygiene/`](psa-hygiene/) | Keep Your PSA Clean: Stale Tickets, Missing Contacts and Wrong Statuses | Workflow (run weekly by a Routine, or by hand) | [AAI-00050](https://automations.cloudradial.com/marketplace/AAI-00050) |
| [`qbr-dashboard/`](qbr-dashboard/) | Live QBR Dashboard | Workflow (one PowerShell step, no AI) plus a 4-widget dashboard | [AAI-00087](https://automations.cloudradial.com/marketplace/AAI-00087) |
| [`qbr-data-pack/`](qbr-data-pack/) | Have Every Client's QBR Numbers Ready on One Planner Card | Workflow (PowerShell, no AI, read-only except one internal Planner card) | [AAI-00065](https://automations.cloudradial.com/marketplace/AAI-00065) |
| [`recurring-issue-finder/`](recurring-issue-finder/) | Recurring Issue Finder | Pulsar (setup guide) + Agent + Workflow | [AAI-00094](https://automations.cloudradial.com/marketplace/AAI-00094) |
| [`related-ticket-detection/`](related-ticket-detection/) | Spot Duplicate and Related Tickets as They Arrive | Workflow (PowerShell steps plus one AI Prompt step) | [AAI-00052](https://automations.cloudradial.com/marketplace/AAI-00052) |
| [`remove-empty-flexible-asset-type/`](remove-empty-flexible-asset-type/) | Remove a Flexible Asset Type You No Longer Use | Workflow | [AAI-00041](https://automations.cloudradial.com/marketplace/AAI-00041) |
| [`risky-signin-response/`](risky-signin-response/) | Respond to Risky Microsoft 365 Sign-ins Within the Hour | Workflow (run hourly by a Routine, or by hand) | [AAI-00046](https://automations.cloudradial.com/marketplace/AAI-00046) |
| [`rmm-agent/`](rmm-agent/) | Safe Device Fixes and Patch Checks Through Your RMM | Agent | [AAI-00037](https://automations.cloudradial.com/marketplace/AAI-00037) |
| [`rmm-auto-remediation/`](rmm-auto-remediation/) | Fix Common Workstation Alerts Without a Technician | Workflow (agent plus one PowerShell step) | [AAI-00036](https://automations.cloudradial.com/marketplace/AAI-00036) |
| [`role-change-mover/`](role-change-mover/) | Move a User to a New Department Without Missing Any Access | Workflow | [AAI-00043](https://automations.cloudradial.com/marketplace/AAI-00043) |
| [`scalepad-cloudradial-alignment/`](scalepad-cloudradial-alignment/) | Review Messy ScalePad Data Before You Migrate | Agent + Workflow | [AAI-00033](https://automations.cloudradial.com/marketplace/AAI-00033) |
| [`scalepad-cloudradial-sync/`](scalepad-cloudradial-sync/) | Move Off ScalePad Without Losing Your Data | Workflow | [AAI-00030](https://automations.cloudradial.com/marketplace/AAI-00030) |
| [`scalepad-warranty-sync/`](scalepad-warranty-sync/) | Keep Warranty Dates Current From ScalePad | Workflow (one PowerShell step, no AI) | [AAI-00088](https://automations.cloudradial.com/marketplace/AAI-00088) |
| [`secure-score-assessment/`](secure-score-assessment/) | Turn Microsoft Secure Score into a Client Assessment | Workflow | [AAI-00001](https://automations.cloudradial.com/marketplace/AAI-00001) |
| [`secure-score-reviewer/`](secure-score-reviewer/) | Keep a Client's Microsoft Secure Score Climbing | Pulsar (custom agent plus a goal workflow) | [AAI-00097](https://automations.cloudradial.com/marketplace/AAI-00097) |
| [`security-posture-review/`](security-posture-review/) | See Every Client's Security Risks Across Your Whole Stack, Every Week | Workflow (run weekly by a Routine) plus agent | [AAI-00103](https://automations.cloudradial.com/marketplace/AAI-00103) |
| [`service-desk-metrics/`](service-desk-metrics/) | See Every Client's Service Desk Numbers, and the Tickets Behind Them | Workflow (one PowerShell step, no AI) that builds its own dashboard | Not listed |
| [`shared-mailbox-dl/`](shared-mailbox-dl/) | Create Shared Mailboxes and Distribution Lists on Request | Workflow | Not listed |
| [`sla-breach-report/`](sla-breach-report/) | See Every SLA Breach Before Your Clients Do | Workflow (PowerShell steps, no AI), run weekly by a Routine | [AAI-00049](https://automations.cloudradial.com/marketplace/AAI-00049) |
| [`smart-acknowledgement/`](smart-acknowledgement/) | Acknowledge Every New Ticket Personally | Workflow (PowerShell steps plus one AI Prompt step) | [AAI-00059](https://automations.cloudradial.com/marketplace/AAI-00059) |
| [`software-install-datto/`](software-install-datto/) | Software Requests Your RMM Installs | Workflow (one PowerShell step, no AI) | [AAI-00084](https://automations.cloudradial.com/marketplace/AAI-00084) |
| [`split-request-two-tickets/`](split-request-two-tickets/) | Turn One Request into a Service Ticket and a Quote | Workflow + Agent | [AAI-00034](https://automations.cloudradial.com/marketplace/AAI-00034) |
| [`stale-guest-cleanup/`](stale-guest-cleanup/) | Find and Clean Up Unused Microsoft 365 Accounts and Guests | Workflow (run monthly by a Routine, or by hand) | [AAI-00064](https://automations.cloudradial.com/marketplace/AAI-00064) |
| [`status-change-updates/`](status-change-updates/) | Tell Requesters in Plain Language When Their Ticket Changes Status | Workflow (PowerShell steps plus one AI Prompt step) | [AAI-00054](https://automations.cloudradial.com/marketplace/AAI-00054) |
| [`status-page-watcher/`](status-page-watcher/) | Outage Alerts from Vendor Status Pages | Workflow (one PowerShell step, no AI), run every 10 minutes by a Routine | [AAI-00083](https://automations.cloudradial.com/marketplace/AAI-00083) |
| [`tech-out-of-office-check/`](tech-out-of-office-check/) | Stop Tickets Landing on Technicians Who Are Out | Workflow (PowerShell steps, no AI), run every few minutes by a Routine | [AAI-00091](https://automations.cloudradial.com/marketplace/AAI-00091) |
| [`thank-you-close/`](thank-you-close/) | Close Tickets When the Client Says Thanks | Workflow (one PowerShell step) | [AAI-00078](https://automations.cloudradial.com/marketplace/AAI-00078) |
| [`ticket-routing/`](ticket-routing/) | Send Every Ticket to the Right Engineer | Agent + Workflow (ServiceAI Triage Action) | Not listed |
| [`ticket-triage-form/`](ticket-triage-form/) | Ticket Triage from Portal Forms | Workflow (PowerShell plus one AI prompt) | [AAI-00072](https://automations.cloudradial.com/marketplace/AAI-00072) |
| [`ticket-triage-settings/`](ticket-triage-settings/) | Ticket Triage Settings | Workflow (one PowerShell step, no AI) | [AAI-00073](https://automations.cloudradial.com/marketplace/AAI-00073) |
| [`time-entry-review/`](time-entry-review/) | Catch Missing and Low-Detail Time Before It Costs You a Bill | Workflow (run daily by a Routine, or by hand) | [AAI-00051](https://automations.cloudradial.com/marketplace/AAI-00051) |
| [`troubleshooting-article-delivery/`](troubleshooting-article-delivery/) | Send the Right Fix-It Article the Moment a Ticket Arrives | Workflow (PowerShell steps, no AI) | [AAI-00053](https://automations.cloudradial.com/marketplace/AAI-00053) |
| [`ucp-webhook-echo/`](ucp-webhook-echo/) | See Exactly What a Portal Form Sends to AutomationAI | Workflow (PowerShell, no AI) | Not listed |
| [`user-offboarding/`](user-offboarding/) | Offboard a Departing Employee in One Reviewed Run | Workflow (two PowerShell steps, no AI) | [AAI-00068](https://automations.cloudradial.com/marketplace/AAI-00068) |
| [`verify-the-caller/`](verify-the-caller/) | Verify a Caller Before You Help Them | Workflow (one PowerShell step) | [AAI-00095](https://automations.cloudradial.com/marketplace/AAI-00095) |
| [`vip-ticket-alert/`](vip-ticket-alert/) | Alert the Account Manager When a VIP Client Opens a Ticket | Workflow (PowerShell steps, no AI) | [AAI-00047](https://automations.cloudradial.com/marketplace/AAI-00047) |
| [`waiting-on-client-nudge/`](waiting-on-client-nudge/) | Nudge Clients Who Haven't Replied, Then Close the Ticket | Workflow (PowerShell, no AI, runs on a schedule) | [AAI-00060](https://automations.cloudradial.com/marketplace/AAI-00060) |
| [`weekly-client-summary/`](weekly-client-summary/) | Weekly Ticket Summary on the Client's Desktop | Workflow (one PowerShell step, no AI) | [AAI-00082](https://automations.cloudradial.com/marketplace/AAI-00082) |
| [`weekly-fleet-audit/`](weekly-fleet-audit/) | Get a Weekly List of Warranty and Ownership Gaps | Workflow (PowerShell audit + Deliver Result agent) | [AAI-00032](https://automations.cloudradial.com/marketplace/AAI-00032) |

## Conventions

- **Import agents before the workflows that call them.** A workflow's Agent node finds its agent by slug.
- **Secrets** live in the runner's Key Vault. Each README lists the secret names; the files never contain values.
- **Webhooks** ship disabled and without a secret. Enable the webhook under **Properties → Webhook** after import; AutomationAI then issues the URL and secret.
- **Model.** Agents and Agent nodes leave `model` blank, so they run on the tenant's own AI provider (OpenAI or Anthropic). Don't pin a model name such as `gpt-5.4`: a tenant on a different provider has no model by that name, and the run fails.
- **Dry run** is set only by `dryRunDefault` in an agent file. Repo copies ship in dry run where the agent supports it, and each agent's README explains how to go live.
- **Knowledge grounding** points at your tenant's document IDs, so it can't be exported. Re-attach it after every import.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT
