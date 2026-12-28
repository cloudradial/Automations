# CloudRadial UCP MCP Plugin - Claude Cowork

Manage your clients' CloudRadial portals by asking Claude in plain English. Look up a client, set up a portal, build training and assessments, or report across every client, without scripts or switching screens.

## See it in action

**1. Ask in plain English.**

![A request to create a Secure Score Assessment for Contoso, the four tasks completed and a summary of the results](https://raw.githubusercontent.com/cloudradial/Automations/main/cowork-plugin/media/01-ask.png)

**2. An assessment, scored and charted in the client's portal.**

![A Secure Score Assessment in the CloudRadial portal, with a chart each for apps, data, device and identity](https://raw.githubusercontent.com/cloudradial/Automations/main/cowork-plugin/media/02-assessment.png)

**3. A training course, with its lessons and final exam.**

![A Phishing Awareness Training course in the CloudRadial portal with six lessons](https://raw.githubusercontent.com/cloudradial/Automations/main/cowork-plugin/media/03-course.png)

The first picture is an illustration, and Contoso is a made-up client. The other two are from a demo portal.

## What you can ask

- **Get started.** Claude connects to your portal and gives you a tour. "Set up the CloudRadial plugin"
- **Look up a client and prepare for a meeting.** Get a client's portal at a glance before a call or a QBR. "Prepare me for my meeting with Contoso"
- **Set up a client portal.** Add companies and users, build request forms, seed knowledge base articles, and create courses and assessments. "Seed Contoso with 10 starter KB articles"
- **Run the service day to day.** Check training progress, audit portal content, and keep your company list tidy. "Who has completed the security training at Acme Corp?"
- **Devices and lifecycle.** See warranty status and plan hardware refreshes. "Which of Contoso's devices are out of warranty?"
- **Compliance and satisfaction.** Check assessment results, Microsoft Secure Score and client feedback, for one client or all of them. "Roll up assessment scores across all my clients"
- **Communicate with clients.** Put a notice on users' desktops with Signal, or a banner or message in their portal, after you approve the audience and wording. "Remind Pat Jones that their password expires Friday"
- **Reports and archives.** Upload report PDFs into clients' archives and find the reports that are late or alerting. "Upload this backup report to Contoso's Nightly Backups folder"
- **Access, policies and audit.** Review who has admin, change roles and feature sets, check policy compliance and licenses, set up webhooks, and see who changed what, with every change previewed first. "Who has admin access in Contoso's portal?"
- **Domains, certificates and reports.** Spot what is about to expire. "Which of my managed domains expire in the next 90 days?"

Claude confirms the company and shows you any change before it writes to your portal. A few things, such as portal branding, SSO and connecting integrations, still happen in the portal itself, and Claude lists those for you instead.

[See every example prompt](https://github.com/cloudradial/Automations/tree/main/cowork-plugin/cloudradial-ucp#technical-details)

## What it protects

- **Your API keys never go into chat.** You type them into a private form that opens on your own computer.
- **Keys are checked before they are saved.** Bad keys are never stored.
- **Keys stay in your computer's own secure keychain.** Windows Credential Manager, macOS Keychain, or Linux Secret Service. Nothing is saved to a plain file.
- **Nothing is hosted.** The plugin runs on your computer and talks straight to CloudRadial. There is no separate server to deploy.

## Works with

- Claude Cowork, Claude Desktop and Claude Code
- Windows, macOS and Linux
- CloudRadial portals in the US or the EU
- Using ChatGPT Codex instead? See the [Codex version](https://github.com/cloudradial/Automations/tree/main/codex-plugin).

## What you need

- A CloudRadial public key and private key, from **Partner → Settings → Configuration → Integrations → API** (Add API Key) in your CloudRadial admin portal
- Node.js 18 or newer on your computer
- An internet connection the first time you set it up, so the plugin can install its keychain helper

## Set it up

You install the plugin once in each Claude app you use, but you enter your keys only once per computer.

1. **Install the plugin.** The easiest way is the community marketplace. Type these two commands:
   ```
   /plugin marketplace add anthropics/claude-plugins-community
   /plugin install cloudradial-ucp@claude-community
   ```
   Or [**download cloudradial-ucp.plugin**](https://github.com/cloudradial/Automations/releases/latest/download/cloudradial-ucp.plugin). It is one file for Windows, macOS and Linux. See what is new in the [release notes](https://github.com/cloudradial/Automations/releases/latest).
2. **Add the file to your app.**
   - **Cowork:** drag the file into the Cowork window and approve it.
   - **Claude Desktop:** drag the file into the app, then quit and reopen Claude Desktop.
   - **Claude Code:** run `claude /plugin install` followed by the file's location, then restart Claude Code.
3. **Connect your portal.** Start a new conversation and type **Setup the CloudRadial Plugin**. A form opens in your browser. Enter your public and private keys, pick US or EU, and save.
4. **Try it.** Ask "Prepare me for my meeting with Contoso", using one of your own clients.

## Need more detail?

The [technical details](https://github.com/cloudradial/Automations/tree/main/cowork-plugin/cloudradial-ucp#technical-details) list every example prompt, the skills and tools, how keys are stored, and troubleshooting.

## What's new

**2.8.1** ([release notes](https://github.com/cloudradial/Automations/releases/tag/v2.8.1))
- New example pictures in the skill guides, using demo data only, and two picture links fixed. Nothing about how the plugin works has changed.

**2.8.0** ([release notes](https://github.com/cloudradial/Automations/releases/tag/v2.8.0))
- Covers the rest of the CloudRadial API: security roles and role assignments, feature sets, support PINs, policy review and exceptions, licenses and who holds them, webhooks, the audit log and sync logs, Signal devices, and Microsoft 365 groups and admins.
- Create assessments and templates directly, edit single questions, and record answers without re-importing a spreadsheet.
- Dashboard widgets, media and quickstart file uploads, and attachments on portal messages.
- Every change to access, policies, licenses or webhooks is previewed and waits for your yes. Webhook secrets and header values never go into chat.
- New skills: Access Control, Policies & Licenses, and Webhooks & Audit (31 tools, 20 skills).

**2.7.0** ([release notes](https://github.com/cloudradial/Automations/releases/tag/v2.7.0))
- Signal desktop notices: preview who a message reaches, send, check who read or acknowledged it, and retract it. Portal banners and portal messages.
- Upload report files (PDF, XLSX and more) into clients' archive folders, set up folders for every client, and find overdue or alerting reports.
- Microsoft Secure Score for one client or all of them, with the top improvement actions; it also feeds the QBR deliverable.
- Run, archive and delete assessments, and remove course enrollments.
- Fixes: menu edits no longer fail with HTTP 415, large lists can be read in full, and deleting a partner-level token needs confirmation.
- New skills: Client Communications and Report Archive.

**2.6.4** ([release notes](https://github.com/cloudradial/Automations/releases/tag/v2.6.4))
- Fixed "Forbidden" when saving API keys in the local setup form.

Earlier versions are on the [releases page](https://github.com/cloudradial/Automations/releases?q=v2.&expanded=true).

---

## Technical details

**Marketplace ID:** AAI-00007 | **Type:** Plugin (Claude) | **Version:** 2.8.1

## Install: start here

You install this once **for each Claude app you use** (Cowork, Claude Code, or Claude Desktop). The good news: you enter your CloudRadial keys only **once per computer**; they're stored securely on your computer and shared automatically with every Claude app on that machine.

> **Requirement:** Node.js 18+ must be installed and on your PATH. First-time secure-storage setup also requires npm and network access to npm. The plugin runs its MCP server locally by launching `node`, so there's nothing to host and no service to deploy.

### Step 1: Install the plugin

**From the community marketplace (recommended):**

```
/plugin marketplace add anthropics/claude-plugins-community
/plugin install cloudradial-ucp@claude-community
```

**Or install the single plugin file directly.** [**Download cloudradial-ucp.plugin**](https://github.com/cloudradial/Automations/releases/latest/download/cloudradial-ucp.plugin). It's one file that works on macOS, Windows, and Linux ([release notes](https://github.com/cloudradial/Automations/releases/latest)); then add it to your Claude app:

- **Cowork:** drag the file into the Cowork window, and approve it when asked.
- **Claude Desktop:** drag the file into the app (or add it from the plugin gallery), then **quit and reopen** Claude Desktop.
- **Claude Code:** run `claude /plugin install <path-to-the-downloaded-file>`, then restart Claude Code.

> Using more than one of these apps? Install it into each one.

### Step 2: Turn it on

Start a new conversation and type:

> **Setup the CloudRadial Plugin**

Setup first detects your OS/CPU, installs the matching native keyring dependency, and verifies OS-keychain storage. It then opens a local browser form where you enter your CloudRadial public/private keys from **Partner → Settings → Configuration → Integrations → API** (Add API Key) and select US or EU. Keys are validated directly with CloudRadial and saved in your OS keychain. **Do not paste API keys into chat.**

### Step 3: Try something

Pick anything from **What you can do** below, or just ask Claude in your own words.

<!-- prompts:start -->
<!-- Generated from cowork-plugin/cloudradial-ucp/PROMPTS.md by scripts/sync-prompts.mjs. Edit PROMPTS.md, not this block. -->

## What you can do

Copy a prompt into Claude or Codex and swap in your own company names or IDs. Each one links to the full prompt in that skill's guide, which shows what to ask for, what you get, and what to watch for. The plugin confirms the company and shows you any change before it writes to your portal. Every prompt works through the CloudRadial API, in both the Claude (Cowork, Claude Desktop, Claude Code) and Codex versions of the plugin.

### Get started

| Say this | Skill | Full prompt |
|---|---|---|
| `Set up the CloudRadial plugin` | setup | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/setup/README.md#set-up-the-plugin) |
| `Is the CloudRadial plugin configured?` | setup | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/setup/README.md#check-the-connection) |
| `Give me a tour of the CloudRadial plugin` | setup | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/setup/README.md#take-a-tour) |

### Look up a client and prepare for a meeting

| Say this | Skill | Full prompt |
|---|---|---|
| `Look up Acme Corp in CloudRadial` | portal-lookup | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/portal-lookup/README.md#find-a-client) |
| `Prepare me for my meeting with Contoso` | portal-lookup | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/portal-lookup/README.md#prepare-for-a-meeting) |
| `How is Acme Corp doing in their portal?` | portal-lookup | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/portal-lookup/README.md#check-portal-adoption) |
| `Prep a QBR for Acme Corp` | portal-setup | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/portal-setup/README.md#prep-a-qbr) |

### Set up a client portal

Walk a new client through implementation, or set up one area at a time. The plugin does every step the API supports and gives you a short list of the steps that stay in the portal.

| Say this | Skill | Full prompt |
|---|---|---|
| `What does Contoso need next?` | portal-setup | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/portal-setup/README.md#plan-the-next-step) |
| `Walk me through Session 2 for company 42` | portal-setup | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/portal-setup/README.md#run-an-implementation-session) |
| `Create a new company called Acme Corp` | company-management | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/company-management/README.md#create-a-company) |
| `Add jane@contoso.com, Jane Doe, to Contoso's portal` | user-management | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/user-management/README.md#add-a-user) |
| `Build a New User request form for Acme Corp` | content-management | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/content-management/README.md#build-a-request-form) |
| `Seed Contoso with 10 starter KB articles` | content-management | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/content-management/README.md#seed-a-knowledge-base) |
| `Add a "Get Help" menu tile to Contoso's portal` | content-management | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/content-management/README.md#add-a-menu-tile) |
| `Build a Service Overview dashboard on Contoso's portal` | content-management | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/content-management/README.md#build-a-portal-dashboard) |
| `Add a quickstart to Contoso's home page` | reporting-admin | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/reporting-admin/README.md#add-a-quickstart) |
| `Set Contoso's SupportPhone token to 555-0100` | reporting-admin | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/reporting-admin/README.md#set-a-replacement-token) |
| `Build a phishing-awareness course for Contoso` | course-management | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/course-management/README.md#build-a-training-course) |
| `Create a CIS Controls assessment for Contoso` | assessment-compliance | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/assessment-compliance/README.md#create-an-assessment-from-questions) |
| `Add contoso.com as a managed domain` | service-management | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/service-management/README.md#add-a-domain) |

### Run the service day to day

| Say this | Skill | Full prompt |
|---|---|---|
| `Who has completed the security training at Acme Corp?` | course-management | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/course-management/README.md#check-who-finished) |
| `Audit Contoso's portal content` | content-management | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/content-management/README.md#audit-portal-content) |
| `List all my companies` | company-management | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/company-management/README.md#list-and-audit-companies) |
| `Rename the "Office 365 Only" company group` | company-management | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/company-management/README.md#rename-a-company-group) |
| `Remove Sam from the phishing course at Contoso` | course-management | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/course-management/README.md#remove-someone-from-a-course) |

### Communicate with clients

Put a notice on client users' desktops with Signal, or a banner or message in their portal. The plugin shows you who it reaches and the exact message, and sends nothing until you say yes.

| Say this | Skill | Full prompt |
|---|---|---|
| `Remind Pat Jones at Contoso that their password expires Friday` | client-communications | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/client-communications/README.md#send-a-personal-reminder) |
| `Announce Saturday's maintenance window to everyone at Contoso` | client-communications | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/client-communications/README.md#announce-planned-maintenance) |
| `Send an urgent outage notice to the Microsoft 365 company group` | client-communications | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/client-communications/README.md#send-an-outage-notice) |
| `Who has acknowledged the password reminder?` | client-communications | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/client-communications/README.md#check-who-read-it) |
| `Retract this morning's outage notice` | client-communications | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/client-communications/README.md#retract-a-notice) |
| `Add a banner for the Managed Plus group about our after-hours line` | client-communications | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/client-communications/README.md#add-a-portal-banner) |
| `Post an important message to Contoso's portal about the new password policy` | client-communications | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/client-communications/README.md#post-a-portal-message) |

### Reports and archives

| Say this | Skill | Full prompt |
|---|---|---|
| `Upload this backup report to Contoso's Nightly Backups folder` | report-archive | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/report-archive/README.md#upload-a-report) |
| `Upload this month's patch reports, one per client` | report-archive | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/report-archive/README.md#upload-a-batch-for-every-client) |
| `Give every client a Security Audits archive folder` | report-archive | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/report-archive/README.md#set-up-a-folder-for-every-client) |
| `Which clients haven't received their reports on time?` | report-archive | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/report-archive/README.md#find-overdue-reports) |
| `Which of Contoso's archived reports raised an alert this month?` | report-archive | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/report-archive/README.md#find-failed-reports) |
| `Publish Contoso's Q4 review PDF to their portal and let them know` | client-deliverable | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/client-deliverable/README.md#publish-the-qbr-to-the-clients-portal) |

### Devices and lifecycle

| Say this | Skill | Full prompt |
|---|---|---|
| `Which of Contoso's devices are out of warranty?` | endpoint-reporting | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/endpoint-reporting/README.md#warranty-report) |
| `Set the warranty end date on Contoso's laptop` | endpoint-reporting | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/endpoint-reporting/README.md#write-a-warranty-date-by-hand) |
| `Build hardware refresh cards for Contoso` | endpoint-lifecycle-cards | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/endpoint-lifecycle-cards/README.md#build-refresh-cards) |
| `Build a hardware refresh roadmap for Contoso` | client-deliverable | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/client-deliverable/README.md#build-a-refresh-roadmap) |

### Compliance and satisfaction

| Say this | Skill | Full prompt |
|---|---|---|
| `How is Contoso doing on compliance?` | assessment-compliance | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/assessment-compliance/README.md#check-compliance) |
| `Turn this spreadsheet into an assessment` | assessment-compliance | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/assessment-compliance/README.md#import-a-spreadsheet) |
| `Roll up assessment scores across all my clients` | assessment-export | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/assessment-export/README.md#roll-up-every-client) |
| `What's Contoso's Secure Score and its five biggest quick wins?` | assessment-compliance | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/assessment-compliance/README.md#find-secure-score-quick-wins) |
| `Rank all my clients by Secure Score, lowest first` | assessment-export | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/assessment-export/README.md#compare-secure-score-across-clients) |
| `Add Contoso's Secure Score to their QBR` | client-deliverable | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/client-deliverable/README.md#add-secure-score-to-the-qbr) |
| `Mark MFA compliant in Contoso's "2026 Security Review"` | assessment-compliance | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/assessment-compliance/README.md#record-answers) |
| `Run Contoso's "2026 Security Review" assessment` | assessment-compliance | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/assessment-compliance/README.md#run-an-assessment) |
| `Delete the empty "Test Review" assessment in Contoso's portal` | assessment-compliance | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/assessment-compliance/README.md#delete-a-test-assessment) |
| `What feedback has Contoso submitted in the last 30 days?` | feedback-analysis | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/feedback-analysis/README.md#review-recent-feedback) |
| `Fix a feedback entry for ticket 123456` | feedback-analysis | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/feedback-analysis/README.md#fix-a-feedback-entry) |
| `Move feedback to another company` | feedback-analysis | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/feedback-analysis/README.md#move-feedback-to-another-company) |
| `Which of my clients have the lowest CSAT this quarter?` | feedback-analysis | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/feedback-analysis/README.md#compare-satisfaction) |

### Access and security

Roles, role assignments, feature sets and support PINs. Every change is previewed and waits for your yes.

| Say this | Skill | Full prompt |
|---|---|---|
| `Who has admin access in Contoso's portal?` | access-control | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/access-control/README.md#review-who-has-access) |
| `Give Pat Jones the Approver role at Contoso` | access-control | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/access-control/README.md#give-someone-a-role) |
| `Create a "Ticket Viewer" role` | access-control | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/access-control/README.md#create-a-role) |
| `Move Contoso and Fabrikam onto the Essentials feature set` | access-control | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/access-control/README.md#change-which-companies-use-a-feature-set) |
| `Set Pat Jones's support PIN` | access-control | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/access-control/README.md#set-a-support-pin) |
| `Revoke the Signal install on Pat's stolen laptop` | access-control | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/access-control/README.md#reset-or-revoke-a-signal-device) |

### Policies, licenses and Microsoft 365

| Say this | Skill | Full prompt |
|---|---|---|
| `Which of Contoso's policies are failing?` | policies-licenses | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/policies-licenses/README.md#review-policy-compliance) |
| `Ignore the encryption exception on Contoso's build server` | policies-licenses | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/policies-licenses/README.md#accept-a-policy-exception) |
| `Add a policy that flags computers over 5 years old` | policies-licenses | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/policies-licenses/README.md#add-a-policy) |
| `Which licenses have the most unused seats?` | policies-licenses | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/policies-licenses/README.md#find-unused-licenses) |
| `Who at Contoso holds a Microsoft 365 E3 license?` | policies-licenses | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/policies-licenses/README.md#check-who-holds-a-license) |
| `Who are Contoso's Microsoft 365 admins?` | policies-licenses | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/policies-licenses/README.md#list-microsoft-365-admins) |

### Webhooks and audit

| Say this | Skill | Full prompt |
|---|---|---|
| `Create a "PSA intake" webhook` | webhooks-audit | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/webhooks-audit/README.md#create-a-webhook) |
| `Send a test to the "PSA intake" webhook` | webhooks-audit | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/webhooks-audit/README.md#test-a-webhook) |
| `Why did the "PSA intake" webhook stop working?` | webhooks-audit | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/webhooks-audit/README.md#find-out-why-a-webhook-failed) |
| `Rotate the signing secret on the "PSA intake" webhook` | webhooks-audit | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/webhooks-audit/README.md#rotate-a-signing-secret) |
| `Who changed Contoso's portal this week?` | webhooks-audit | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/webhooks-audit/README.md#see-who-changed-what) |
| `Did Contoso's PSA ticket sync run today?` | webhooks-audit | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/webhooks-audit/README.md#check-a-sync) |

### Domains, certificates and reports

| Say this | Skill | Full prompt |
|---|---|---|
| `Which of my managed domains expire in the next 90 days?` | service-management | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/service-management/README.md#domain-expirations) |
| `Which of Contoso's certificates expire in the next 30 days?` | reporting-admin | [Open](https://github.com/cloudradial/Automations/blob/main/cowork-plugin/cloudradial-ucp/skills/reporting-admin/README.md#certificate-expirations) |

### What stays in the portal

The CloudRadial API doesn't cover these, so the plugin lists them for you instead of doing them: portal branding (logo, colors, theme), SSO, connecting integrations (PSA, Microsoft 365, RMM), deploying the endpoint agent, approval workflows and automations on a request form, the feedback widget and CSAT surveys, scheduled report delivery, a course's exam passing score, and copying an assessment template. Signal messages need Signal enabled for your partner account.

For work that should run on its own (on a schedule, from a form, or from ServiceAI), use the matching [AutomationAI automations](https://github.com/cloudradial/Automations/tree/main).

<!-- prompts:end -->

## How it works

```
You in Claude
     |
     |  MCP tool calls (over stdio)
     v
Bundled MCP server  (server/index.mjs, inside the plugin, spawned by your Claude app)
     |
     |  HTTPS with HTTP Basic auth (keys from OS keychain or existing env vars)
     v
CloudRadial API V2
```

The MCP server ships as portable JavaScript in one plugin file. First-time setup installs the pinned `@napi-rs/keyring@2.1.0` native dependency matching the current OS/CPU/libc into a per-user runtime cache. Native binaries are not bundled in the plugin. Credentials are stored in the OS keychain; there is no encrypted-file fallback. Existing environment-variable configurations remain supported.

## Skills (20)

Each skill below has a partner-facing **README** with full example prompts, what you get, and what to watch for. Click the skill name for its guide.

| Skill | What it does |
|-------|--------------|
| **[setup](skills/setup/README.md)** | Native keyring setup and verification, local credential form, and connection validation |
| **[portal-setup](skills/portal-setup/README.md)** | Walk a client through their 5-session CloudRadial implementation; 8 CSA pain-point playbooks; content seeding |
| **[portal-lookup](skills/portal-lookup/README.md)** | Look up companies, check portal status, assess LOMG lifecycle stage, prepare for meetings |
| **[content-management](skills/content-management/README.md)** | Create and manage articles, catalogs, menus, courses, lessons, and assessments |
| **[company-management](skills/company-management/README.md)** | Create, update, delete, and group companies; account managers; portal branding |
| **[user-management](skills/user-management/README.md)** | Look up users by email/name, list users by company, analyze user adoption |
| **[endpoint-reporting](skills/endpoint-reporting/README.md)** | List endpoints, warranty reports, device inventory, application audits |
| **[endpoint-lifecycle-cards](skills/endpoint-lifecycle-cards/README.md)** | Maintain one Planner card per hardware-refresh category (Replace, Plan, Upgrade, Retain…) with triage priority |
| **[course-management](skills/course-management/README.md)** | Create training courses and lessons (from a topic, document, or YouTube link); check enrollments |
| **[assessment-compliance](skills/assessment-compliance/README.md)** | Review assessments, create or refresh an assessment from questions or a spreadsheet, flexible assets |
| **[assessment-export](skills/assessment-export/README.md)** | Roll up assessment results across every client into an executive summary |
| **[client-deliverable](skills/client-deliverable/README.md)** | Build a vCIO-style deliverable: IT roadmap, goals, budget, machine audit, Microsoft licenses |
| **[feedback-analysis](skills/feedback-analysis/README.md)** | Analyze user feedback, CSAT trends, satisfaction reporting |
| **[service-management](skills/service-management/README.md)** | Services, service installs, domains, products, coverage analysis |
| **[reporting-admin](skills/reporting-admin/README.md)** | Archives, certificates, company groups, quickstarts, media, replacement tokens, raw API access |
| **[client-communications](skills/client-communications/README.md)** | Signal desktop notices, portal banners and portal messages, previewed before anything is sent |
| **[report-archive](skills/report-archive/README.md)** | Upload report files into clients' archives, set up archive folders, find overdue or alerting reports |
| **[access-control](skills/access-control/README.md)** | Security roles, role assignments, feature sets, support PINs and Signal installs, every change previewed |
| **[policies-licenses](skills/policies-licenses/README.md)** | Policy review and exceptions, policies, licenses and their users, Microsoft 365 groups and admins |
| **[webhooks-audit](skills/webhooks-audit/README.md)** | Webhook actions (secrets kept out of chat), audit events, sessions and sync logs |

## MCP tools (31)

The MCP server exposes 31 tools:

| Tool | Purpose |
|------|---------|
| `setup_status` | Check whether credentials are configured (returns hint only, never the keys) |
| `setup_secure_storage` | Install the matching native keyring dependency and verify OS-keychain write/read/delete |
| `configure_credentials` | Open the local credential form; takes no API keys as arguments |
| `clear_credentials` | Wipe stored credentials |
| `search_companies` | Search companies by partial name |
| `company_overview` | Full snapshot: details, counts, recent articles + feedback |
| `list_resources` | List any listable resource type with OData filtering; `all_pages` reads every page |
| `count_resources` | Count any resource type with optional filter |
| `get_resource` | Retrieve a single resource by ID (incl. composite keys) |
| `create_resource` | Create a new resource |
| `update_resource` | Update a resource (PUT full / PATCH partial) |
| `delete_resource` | Delete a resource by ID, including assessments and course enrollments |
| `user_lookup` | Find users by email, name, or company |
| `manage_tokens` | List, get, set or delete replacement tokens (`@SupportPhone` and the like), partner-level or per company. Not API keys. Deleting needs an explicit company, and a partner-level delete needs confirmation. |
| `endpoint_update_warranty` | Trigger an async warranty refresh by endpoint serial number |
| `courseenrollment_complete` | Mark a course enrollment as completed (with optional score/comment) |
| `courseenrollment_for_user` | Get a user's enrollment record for a specific course |
| `assessment_import` | Create an assessment and load its questions from a list, a template-layout .xlsx, or a template assessment |
| `assessment_lifecycle` | Create assessments and templates, list templates, read one with its questions, add/update/delete questions, record answers, run, archive or unarchive, delete a run |
| `archive_upload` | Upload report files into a client's archive folder, creating the folder if asked |
| `signal_message` | Signal desktop notices: preview the audience, send, follow up, edit, resolve, retract |
| `m365_secure_score` | Microsoft Secure Score and top improvement actions for one company, or a roll-up of every tenant |
| `access_control` | Role assignments, feature-set companies, license users, support PINs (every write previewed, needs confirmation) |
| `policy_review` | Policy review, a policy's exceptions, ignore or unignore an exception |
| `webhook_action` | Webhook actions: create, update, enable/disable, test, rotate secret (saved to a local file), runs |
| `audit_log` | Audit events, sessions and sync-job logs (read-only) |
| `signal_device` | Signal installs: list, fleet stats, reset, revoke, unrevoke |
| `m365_directory` | A company's Microsoft 365 groups and admin roles (read-only) |
| `dashboard_widgets` | Dashboard widget types and widgets |
| `upload_file` | Upload media, quickstart files and portal message attachments |
| `raw_api_call` | Direct API call for advanced use cases (PATCH bodies are JSON Patch) |

## 46 supported resource types

`company`, `user`, `application_user`, `article`, `endpoint`, `catalog`, `catalog_question`, `assessment`, `feedback`, `service`, `service_install`, `domain`, `course`, `course_enrollment`, `course_lesson`, `course_lesson_history`, `menu`, `product`, `archive_item`, `certificate`, `company_group`, `company_group_company`, `quickstart`, `flexible_asset`, `flexible_asset_type`, `flexible_asset_field`, `endpoint_application`, `endpoint_custom_property`, `media`, `token`, `archive_folder`, `banner`, `dashboard`, `portal_message`, `signal_message` (read; writes go through `signal_message`), `article_feedback`, `assessment_question` (list and count only), `role`, `role_assignment`, `feature_set`, `license`, `user_license` (read), `policy`, `webhook`, `archive_folder_default` and `signal_device` (read). Writes to roles, assignments, feature sets, policies, licenses, webhooks and default archive folders need `confirmed: true`.

Composite-key resources (need extra args on get/update/delete): `archive_item`, `service_install`, `company_group_company`, `course_lesson_history`. `application_user` has no OData listing; get by id only.

## Credentials & security

- **OS keychain required for local setup.** Windows Credential Manager, macOS Keychain, or persistent Linux Secret Service. Setup verifies a temporary write/read/delete before requesting API keys. Linux kernel-keyutils fallback is disabled.
- **Keys stay outside chat.** Enter them in the browser form bound to 127.0.0.1. A random token, origin/host checks, no-store responses, and a ten-minute expiry protect the local session. No keys or session URL are returned through MCP.
- **Validated before storage.** The helper sends keys directly to the selected US/EU CloudRadial API over HTTPS. Failed validation leaves existing stored credentials unchanged.
- **No encrypted-file fallback.** Older encrypted files are detected but are not read, migrated, or deleted automatically. Re-enter keys locally to move to OS-keychain storage.
- **Dependency setup.** The exact keyring version is pinned; npm selects the matching native package. Installation disables lifecycle scripts and requires network access only when the dependency is missing or needs repair.
- **Existing environment overrides.** CLOUDRADIAL_PUBLIC_KEY / CLOUDRADIAL_PRIVATE_KEY remain supported and take precedence. Local setup asks you to remove that client override before replacing it; never paste values into chat.
- **Rotate or remove.** Re-open local setup to rotate. clear_credentials removes OS-keychain entries only, leaving environment overrides and legacy files untouched.

## Things to know

- **OData pagination caps at 200.** The CloudRadial API returns at most 200 results per page. `list_resources` takes `top` and `skip`, or `all_pages: true` to read every row (up to `max_records`, default 5000).
- **Article uses `subject`, not `title`.** Course uses `name`, not `title`. Skills know this, but keep it in mind if you use `raw_api_call`.
- **EU partners:** during setup, choose `https://api.eu.cloudradial.com` as the base URL instead of the US default.

## Documentation

- **[DEPLOYMENT.md](DEPLOYMENT.md)**: Install steps for Claude Desktop, Claude Code, and Cowork, plus troubleshooting.
- **[references/api-reference.md](references/api-reference.md)**: CloudRadial API V2 field-level schema reference.
- **MCP server source:** [`../cloudradial-ucp-mcp/`](../cloudradial-ucp-mcp): the Node project that powers the tools.

## License

MIT
