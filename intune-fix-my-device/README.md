# Fix My Device: Intune Sync, Lock or Passcode Reset from a Portal Form

A user whose laptop or phone is acting up picks a fix in the portal. AutomationAI runs an Intune sync, a remote lock or a passcode reset on that user's own device. A technician approves every action in the Inbox before it runs.

## See it in action

**1. A client picks the fix they need.**

![The Fix my device portal form, filled in with a demo device](media/01-portal-form.png)

**2. AutomationAI checks the request. A valid one goes to the agent, and anything else stops there.**

![The workflow in the AutomationAI designer: Read UCP Request, then Request Valid. If it is, Run Device Action and Internal Note Summary; if not, End Rejected](media/02-designer.png)

The form is from a demo portal and wasn't submitted.

## What your clients see in the portal

A **Fix my device** form with two fields: the action they need (Sync, Lock or Reset passcode) and an optional device name.

## What happens behind the scenes

- **Finds the requester's own devices** in Intune by primary user.
- **Picks the device** named on the form. If no name was given and the user has exactly one device, it uses that device. Otherwise nothing changes and the user's devices are listed in the note.
- **Never touches a device whose primary user is someone else.**
- **Runs only the requested action:** Sync, Remote lock or Reset passcode. It never retires or wipes. For those, see [Lost or Stolen Device](../intune-lost-or-stolen-device/).
- **Approval first:** every Intune device action, including Sync, waits in the AutomationAI Inbox until a technician approves it.
- **Writes an internal note summary.**

## Works with

Microsoft Intune through the Microsoft Intune extension. The form can also be triggered by a ServiceAI Action.

## What you need

- A UCP portal with **Actions** on your request forms
- AutomationAI with the **Microsoft Intune** extension set up on your runner. It needs these Key Vault secrets: `Intune-ApiUrl` (`https://graph.microsoft.com/v1.0`), `Intune-TenantID`, `Intune-ClientID` and `Intune-ClientSecret`.
- An app registration with these Microsoft Graph **application** permissions and admin consent: `DeviceManagementManagedDevices.Read.All`, `DeviceManagementManagedDevices.PrivilegedOperations.All`, `DeviceManagementConfiguration.Read.All`, `DeviceManagementApps.Read.All` and `Device.Read.All`

## Set it up

**Once, in AutomationAI:**

1. **Download** [`intune-fix-my-device.yml`](https://github.com/cloudradial/Automations/blob/main/intune-fix-my-device/intune-fix-my-device.yml).
2. Go to **Workflows > Import** and upload it.
3. Click **Publish**, then **Deploy** to your runner.

**In your UCP portal, add the Fix my device form** with these questions:

1. **Comment**, "Subject", default value `Fix my device`, ticked as the subject.
2. **Multiple choice dropdown**, "What do you need?", options `Sync,Lock,Reset passcode`, required. Field ID `deviceAction`.
3. **Text**, "Device name", optional. Field ID `deviceName`.
4. **Action**, "Fix it", and pick **Fix My Device - Intune Sync, Lock, Passcode (UCP form)**.

**Test it.** Use a test user with a test device. Submit **Sync**, approve the request in the AutomationAI Inbox, and check the device's last check-in time in Intune.

---

## Technical details

**Marketplace ID:** [AAI-00098](https://automations.cloudradial.com/marketplace/AAI-00098) | **Type:** Workflow (PowerShell reader, one Agent, one AI Prompt) | **Version:** 0.1.0

## How it works

```
Start -> Read UCP Request -> Request Valid? -> Run Device Action (Agent) -> Internal Note Summary -> End
                                          \-> End Rejected
```

**Read UCP Request** (PowerShell) normalizes `deviceAction` to `Sync`, `Lock` or `Reset passcode` and rejects anything else.

**Run Device Action** (Agent, `autoApprove: false`) uses `microsoft-intune` and returns `deviceFound`, `deviceId`, `deviceName`, `action`, `result` and `note`.

**Internal Note Summary** (AI Prompt) writes the note to the run output as `summary`. This version does not post the note to the PSA ticket.

## Notes

- **Not yet verified against Intune.** On 2026-12-10, test runs with a requester who doesn't exist ran end to end and changed nothing. In the test tenant, Microsoft Graph returned 401 Forbidden on every Intune call, even with the permissions above granted. That is still being investigated, so no device action has been run yet.
