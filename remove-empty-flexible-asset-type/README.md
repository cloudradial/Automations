# Remove a Flexible Asset Type You No Longer Use

Deletes one flexible asset type you don't need anymore, such as the old "ScalePad Assets" list. The portal has no button to delete these, so this does it for you, and only when the type is empty.

## See it in action

![A run removes the empty Old Hardware List type: it finds the type, checks every company, then deletes it](media/demo.gif)

| An empty type is deleted | A type still in use is left alone |
|---|---|
| ![Run result: Old Hardware List was empty in every company and was deleted](media/01-deleted.png) | ![Run result: Retired Printers was left in place because one company still has a row in it](media/02-left-in-place.png) |

## What happens

Flexible asset types show up as lists under **Infrastructure** in your portal. You tell the workflow which type to remove by its exact name (it uses "ScalePad Assets" if you don't name one). Then it:

1. Finds the type by its exact name. If there's no match, or more than one, it stops.
2. Checks every company for anything stored in that type. If any company still has something in it, it stops and tells you which companies and how many rows each has.
3. If the type is empty everywhere, it shows you that it *would* delete it. Nothing changes until you run it again with `"confirm": true`.
4. With `"confirm": true`, it deletes the type and checks that it's gone.

The usual reason to run it is after the [ScalePad to CloudRadial Sync](https://github.com/cloudradial/Automations/tree/main/scalepad-cloudradial-sync). Older versions put all non-computer hardware into one "ScalePad Assets" list; the current version sorts it by kind of device. Once every company has been synced again, "ScalePad Assets" is empty and can go.

## What it protects

- **It only deletes an empty type.** If even one company still has data in it, nothing is deleted.
- **Only the type you named.** It never deletes any of the items, fields or other types.
- **Preview first.** Without `"confirm": true` it only reports what it would do.

## Works with

CloudRadial only. No PSA is needed.

## What you need

- AutomationAI, with a runner
- Your CloudRadial API keys saved on the runner as `CloudRadial-BaseUrl`, `CloudRadial-PublicKey` and `CloudRadial-PrivateKey` (the same keys other CloudRadial workflows use)

## Set it up

1. **Download** the [workflow file](https://github.com/cloudradial/Automations/blob/main/remove-empty-flexible-asset-type/remove-empty-flexible-asset-type.yml).
2. Go to **Workflows > Import** and upload it.
3. Open the **Find the type**, **Check it is empty** and **Delete if empty** steps. Under **Company**, pick the company whose runner keys should be used, then save.
4. Click **Publish**, then **Deploy**.

**To remove a type:**

1. **Preview.** Run it with the type's exact name, for example `{"typeName": "ScalePad Assets"}`. It reports what it found and whether it would delete the type. Nothing changes.
2. **Delete.** Run it again with `{"typeName": "ScalePad Assets", "confirm": true}`.

**Test it.** Run the preview and check the result names the right type and shows zero rows before you delete anything.

## Need more detail?

See the [technical details](https://github.com/cloudradial/Automations/tree/main/remove-empty-flexible-asset-type#technical-details) for how the workflow is built, its inputs and every possible result.

---

## Technical details

**Formerly:** Remove Empty Flexible Asset Type | **Marketplace ID:** AAI-00041 | **Type:** Workflow (PowerShell, no AI) | **Version:** 2.0.0

## Files

| What | Link |
|---|---|
| View `remove-empty-flexible-asset-type.yml` | [GitHub](https://github.com/cloudradial/Automations/blob/main/remove-empty-flexible-asset-type/remove-empty-flexible-asset-type.yml) |
| All files in this automation | [remove-empty-flexible-asset-type](https://github.com/cloudradial/Automations/tree/main/remove-empty-flexible-asset-type) |
| Change history | [Commits](https://github.com/cloudradial/Automations/commits/main/remove-empty-flexible-asset-type) |
| Marketplace listing | [AAI-00041](https://automations.cloudradial.com/marketplace/AAI-00041) |

## How it works

`Start → Run inputs → Find the type → Check it is empty → Delete if empty → End`

| Step | Type | What it does |
|---|---|---|
| Run inputs | PowerShell | Reads `typeName` (default `ScalePad Assets`) and `confirm` (default `false`). |
| Find the type | PowerShell | `GET /v2/odata/flexibleassettype` filtered on the exact name. Stops on no match or more than one match. Read-only. |
| Check it is empty | PowerShell | Pages through `/v2/odata/flexibleasset` for that type across **all** companies (200 at a time) and groups any rows by company, with each company's name. Also counts the type's fields. Read-only. |
| Delete if empty | PowerShell | If the type was found, is empty and `confirm` is true: `DELETE /v2/flexible-asset-type/{id}`, then reads the type list again to confirm it's gone. Otherwise reports why it didn't delete. |

Version 1 ran the CloudRadial UCP Reporting agent and waited for an approval in the Inbox. Version 2 does the same checks in plain PowerShell steps, so it needs no agent or extension, costs no AI usage, and uses `confirm` instead of an Inbox approval.

## Inputs

| Field | Default | What it does |
|---|---|---|
| `typeName` | `ScalePad Assets` | The exact name of the flexible asset type to remove. |
| `confirm` | `false` | `false`: preview only. `true`: delete the type if it's empty. |

## Results

The **Delete if empty** step's `status`:

- `deleted`: the type was empty and is now gone.
- `pending_confirmation`: the type is empty and would be deleted; run again with `"confirm": true`.
- `left_in_place`: one or more companies still have rows in it. `byCompany` lists each company and its row count.
- `nothing_to_remove`: no type has that exact name, or more than one does.
- `error`: CloudRadial refused the delete; the message gives the reason.

## Notes

- Tested 2026-12-18 in a test tenant against a demo portal: a type with one row in a demo company was left in place, and an empty type (with one field defined) was deleted and confirmed gone.
- **Requires:** AutomationAI + runner secrets `CloudRadial-BaseUrl`, `CloudRadial-PublicKey`, `CloudRadial-PrivateKey`.
