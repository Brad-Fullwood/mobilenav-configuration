# MobileNAV Configuration WMS

Satellite app for [MobileNAV Configuration](../MobileNAV%20Configuration/README.md). It contributes the doctor checks and workarounds that need **WMS MobileNAV** (MULTISOFT) installed, through an `enumextension` of `"BJF Diagnostic Check Type"`:

| Check | Catches |
|---|---|
| **Inventory Setup** | Package number series, package tracking and the undefined package number not set; the Move-posts-own-lines workaround active. |
| **Package Consistency** | Package No. Information records without a matching MUL WMS Package record, which the WMS integrity check hard-gets after every package posting. |
| **Split Packages** | Packages whose stock is spread over more than one bin, which fails every posting that touches them. The fix posts a reclassification consolidating the package into the bin holding most of it, carrying lot, serial and package tracking. |
| **Movement Journals** | MobileNAV User Setup without a Movement Journal Name; the batch missing on a Transfer-type template; the batch lacking a No. Series, which makes Move/Split Package fail with "Document No. must have a value". The fix assigns an `MNMOVE` series, creating it if needed. |
| **Item Tracking Codes** | "Package Info. Inb./Outb. Must Exist" enabled without the create-on-posting workaround, which breaks Split/Move Package. Also flags "Package Transfer Tracking" disabled. |
| **Leftover Move Lines** | Lines left in a MobileNAV movement batch, which Move Package posts together with the move. A Blocker when Bin or New Bin Code is missing at a bin-mandatory location, otherwise a Warning. The fix deletes the line with its item tracking. |
| **WMS Licence** | A stored failure of the WMS MobileNAV licence check, with its date and message. There is no automatic fix: open **WMS MobileNAV Licence** and choose **Recheck WMS licence**. |

It also carries workarounds for WMS MobileNAV behaviour that would otherwise need a fix in every customer app:

| Workaround | Fixes |
|---|---|
| **Tote fill** (`src/Workarounds/WMSToteFill.Codeunit.al`) | Registering one pick line from the device stops with *Missing tote no.* while any other Take line on the pick has no tote, because WMS checks the whole pick. When a tote is scanned on a line of a tote pick, the same tote goes on the other Take lines without a tote that belong in it under the pick's Tote Combination (same order, shipment or customer). Found at a customer site, 13 October 2026. |
| **Create Package Info. on Posting** (Item Tracking Code Card, off by default) | Standard BC has "Create SN/Lot No. Info on Posting" but no package equivalent. With "Package Info. Inb./Outb. Must Exist" on, a reclass to a freshly generated package number (MobileNAV Split Package) fails because BC hard-gets Package No. Information for the new number. The workaround creates the missing record for both numbers before the check runs. Remove it once Microsoft ships the standard toggle. |
| **Move Posts Only Its Own Lines** (Inventory Setup, off by default) | `MUL WMS PageFunctions.MovePackage2` posts the whole movement batch instead of the lines it created, so any stale line blocks every Move Package or posts with it. Each item journal line is stamped with its creating session. When enabled, non-interactive postings of a MobileNAV movement batch are narrowed to the current session's lines. Interactive posting and callers that already scope their lines are untouched. Remove it once MultiSoft fixes `MovePackage2`. |

It is a separate app only so the framework installs in environments without WMS MobileNAV. Depends on MobileNAV Configuration 4.0.0.0 and WMS MobileNAV 1.2.0.0. Object ids 77740 to 77759. Run the checks from **MobileNAV Doctor**, **Run all diagnostics**.

## WMS MobileNAV licence check

WMS MobileNAV has no licence key. It asks Multisoft's licence server with the Microsoft Entra tenant id and stores the result in the MUL WMS License Information table. After a failed check, sessions without a client, which includes every device session, reuse the stored failure and do not ask the server again. Only a session in the web client asks again, and it clears the failure when the licence is valid. A device can therefore keep failing after the cause is gone.

The **WMS MobileNAV Licence** page (77758) shows the last check, the last successful check, the first failed check and its message. **Recheck WMS licence** runs WMS MobileNAV's own check from the web client. When the check fails, WMS MobileNAV shows its own message. The app reads the table and does not write it, because clearing the failure without the server's answer would bypass the licence.

## Upgrading from 4.6

Use these steps for target builds of MobileNAV Configuration that include [the schema compatibility fix in #2](https://github.com/Brad-Fullwood/mobilenav-configuration/issues/2). Version 4.15.11.0 restored the three old field definitions as `ObsoleteState = Removed` for upgrades from 4.3.0.0. Validate each starting and target version pair separately.

The WMS app uses new field IDs. The two settings below and **Created Session ID** on Item Journal Line do not transfer automatically. Only the two settings need manual restoration.

1. Before upgrading, record both settings **in each company**. On each **Item Tracking Code Card**, record the code and whether **Create Package Info. on Posting** is on or off. In **Inventory Setup**, record whether **Move Posts Only Its Own Lines** is on or off.
2. Rehearse the upgrade in a representative disposable sandbox with the same starting versions and settings. Upgrade **MobileNAV Configuration** first using normal schema synchronisation. If synchronisation fails, **stop** and investigate the schema difference. Do not retry with `ForceSync` or proceed to WMS.
3. After normal synchronisation succeeds, install or upgrade **MobileNAV Configuration WMS**.
4. In each company, turn **Create Package Info. on Posting** back on only for the recorded codes that had it on. Turn **Move Posts Only Its Own Lines** back on only where it was on. Leave all recorded off values off.
5. Compare both settings with the record for every company and code. Run **MobileNAV Doctor** → **Run all diagnostics** in each company. Resolve any discrepancies before repeating the upgrade elsewhere.

### Offline restoration example

Start with both WMS settings off everywhere. Use this fictional pre-upgrade record as the expected result after step 4.

| Company | Create Package Info. on Posting (LOT-A) | Create Package Info. on Posting (LOT-B) | Move Posts Only Its Own Lines |
|---|---|---|---|
| Demo North | On | Off | On |
| Demo South | Off | Off | Off |

Enable only LOT-A and the Inventory Setup option in Demo North. LOT-B stays off there, and even the identically named LOT-A stays off in Demo South. This example checks restoration decisions only. Confirm normal synchronisation and the resulting settings in the sandbox before treating the upgrade path as tested.
