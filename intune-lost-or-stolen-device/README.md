# Lost or Stolen Device: Intune Lock, Retire or Wipe from a Portal Form

A user reports a lost or stolen laptop or phone in the portal. AutomationAI locks it right away, then retires or wipes it. Every action waits for a technician's approval, and it never auto-approves.

## See it in action

**1. A client reports the missing device.**

![The Lost or stolen device portal form, filled in with a demo device](media/01-portal-form.png)

**2. AutomationAI checks the request. A valid one goes to the agent, and anything else stops there.**

![The workflow in the AutomationAI designer: Read UCP Request, then Request Valid. If it is, Secure Lost Device and Internal Note Summary; if not, End Rejected](media/02-designer.png)

The form is from a demo portal and wasn't submitted.

## What your clients see in the portal

A **Lost or stolen device** form: the device name, what to do (Lock, Retire or Wipe) and when it was last seen.

## What happens behind the scenes

- **Finds the requester's own devices** in Intune and picks the one named on the form. If it can't identify the device exactly, nothing changes and the user's devices are listed in the note.
- **Always locks the device first.**
- **Then runs Retire or Wipe** if that was asked for. The approval request explains the difference: Wipe erases all data, while Retire removes company data only.
- **Approval always:** every action waits in the AutomationAI Inbox. Don't turn on auto-approve for this workflow.
- **Writes an internal note summary.**

## Works with

Microsoft Intune through the Microsoft Intune extension.

## What you need

- A UCP portal with **Actions** on your request forms
- AutomationAI with the **Microsoft Intune** extension set up on your runner. It needs these Key Vault secrets: `Intune-ApiUrl` (`https://graph.microsoft.com/v1.0`), `Intune-TenantID`, `Intune-ClientID` and `Intune-ClientSecret`.
- An app registration with these Microsoft Graph **application** permissions and admin consent: `DeviceManagementManagedDevices.Read.All`, `DeviceManagementManagedDevices.PrivilegedOperations.All`, `DeviceManagementConfiguration.Read.All`, `DeviceManagementApps.Read.All` and `Device.Read.All`

## Set it up

**Once, in AutomationAI:**

1. **Download** [`intune-lost-or-stolen-device.yml`](https://github.com/cloudradial/Automations/blob/main/intune-lost-or-stolen-device/intune-lost-or-stolen-device.yml).
2. Go to **Workflows > Import** and upload it.
3. Click **Publish**, then **Deploy** to your runner.

**In your UCP portal, add the Lost or stolen device form** with these questions:

1. **Comment**, "Subject", default value `Lost or stolen device`, ticked as the subject.
2. **Text**, "Device name", required. Field ID `deviceName`.
3. **Multiple choice dropdown**, "What should we do?", options `Lock,Retire,Wipe`, default `Lock`. Field ID `lostAction`.
4. **Text**, "When and where did you last see it?". Field ID `lastSeen`.
5. **Action**, "Secure it", and pick **Lost or Stolen Device - Intune Retire or Wipe (UCP form)**.

**Test it.** Use a test device you can afford to reset. Submit **Lock**, approve the request in the AutomationAI Inbox, and check the device. Test **Wipe** only on a device you are prepared to erase.

---

## Technical details

**Marketplace ID:** [AAI-00099](https://automations.cloudradial.com/marketplace/AAI-00099) | **Type:** Workflow (PowerShell reader, one Agent, one AI Prompt) | **Version:** 0.1.0

## How it works

```
Start -> Read UCP Request -> Request Valid? -> Secure Lost Device (Agent) -> Internal Note Summary -> End
                                          \-> End Rejected
```

**Read UCP Request** (PowerShell) normalizes `lostAction` to `Lock`, `Retire` or `Wipe`; a blank or unknown value becomes `Lock`.

**Secure Lost Device** (Agent, `autoApprove: false`) uses `microsoft-intune` and returns `deviceFound`, `deviceId`, `deviceName`, `locked`, `retireOrWipe`, `result` and `note`.

**Internal Note Summary** (AI Prompt) writes the note to the run output as `summary`. This version does not post the note to the PSA ticket.

## Notes

- **Not yet verified against Intune.** On 2026-12-10, test runs with a requester who doesn't exist ran end to end, and nothing was locked, retired or wiped. In the test tenant, Microsoft Graph returned 401 Forbidden on every Intune call, even with the permissions above granted. That is still being investigated.
