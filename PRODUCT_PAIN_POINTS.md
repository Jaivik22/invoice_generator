# Biller Pro — Small Business Pain Points & Status

Research synthesized from Reddit (`r/smallbusiness`, `r/Freelancers`, `r/Indianbusinesses`, `r/waveapps`) and Google Play Store 1-star/2-star reviews.

## Status Checklist
- [x] **No bait-and-switch limits:** Offline-first, unlimited invoices & PDF exports, zero signup, edits never count against limits.
- [x] **Zero repeat data entry:** 1-message smart parse (`Bill Rahul 2x Design 5000 18%`), `Repeat` last bill, customer GST/address recall, catalog item price memory.
- [x] **Rigid PDFs solved:** 5 live-switchable templates, auto-fit logos/tables, GST/IGST/non-GST support.
- [x] **Direct UPI QR on Sale Invoice:** Supported via `upi_qr_helper.dart` without needing a Sale Order first.
- [x] **Estimate -> Invoice 1-tap conversion:** `To Invoice` button in `InvoicePreviewScreen` AppBar.
- [x] **Partial payment / Balance Due (Quick Bill Bot):** `Mark 50% Advance` / `Mark Full Paid` chips with live Balance Due.
- [x] **CSV Financial/GST Export helper:** `BackupService.exportInvoicesCsv(...)` ready.
- [ ] **CSV Export UI button:** Wire `BackupService.exportInvoicesCsv` to a button in `home_page.dart`.
- [ ] **Google Drive (`appDataFolder`) Auto-Backup:** 1-tap cloud backup/restore for phone switches without a backend DB.
- [ ] **Reusable saved Bill Templates:** Save/load preset item bundles in 1 tap.
- [ ] **Credit Notes:** Dedicated credit note document type.
- [ ] **Same-name customer support:** Key customers by ID/phone so duplicate names don't collide.

## Why Google Drive (`appDataFolder`) for Backup?
- **Zero server cost & zero signup:** Matches offline-first architecture.
- **User owns their data:** Stored privately in their own Google Drive, survives phone switch/uninstall.
- **Fallback:** Keep local JSON export/import (`backup_service.dart`) for users without a Google account.
