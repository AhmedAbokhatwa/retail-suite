# Retail Suite — Backlog

Tracking system for ideas/features/changes on the Retail Suite mobile app work, mirroring the Frappe Work backlog pattern. Every row is one item; scope only moves into active work once Ahmed marks it **Planned**.

## Numbering convention
IDs go up in steps of 10 within each section (`M-010`, `M-020`, `M-030`...), on purpose — so a new idea that belongs *between* two existing items gets the number in between (e.g. something between M-030 and M-040 becomes `M-035`) instead of forcing a renumber of everything below it. If two things need to land at the same spot, suffix a letter (`M-035a`, `M-035b`).

## Backlog

| ID | Type | Title | Status | Notes |
|----|------|-------|--------|-------|
| **Auth** | | | | |
| M-010 | Feature | Login (Frappe session cookie) | In Progress | See `mobile/lib/core/api`, `mobile/lib/features/auth` |
| **POS / Cart — next up after Auth** | | | | |
| M-015 | Feature | POS Cart screen — cart list, scan-or-search bar with barcode scanning built in, subtotal/discount/total, Cash/Card/Split payment, hold & resume, checkout | In Progress | Merges M-050 + M-120 into one screen per Ahmed's 2026-09-05 direction: barcode scan + split payment live inside the cart itself, not separate later features. Mockup shared in chat. Search/add/checkout built and wired to real backend endpoints (`posapp.get_items`, `invoice.save_invoice`); hold & resume not built yet. |
| M-016 | Technical | POS Profile + default customer picker | Blocked | `M-015`'s search/checkout calls need a real POS Profile (`posapp.get_items` needs the full profile doc) and a customer — currently hardcoded placeholders in `pos_config.dart` (`'Default'` / `'Walk-in Customer'`). Needs Ahmed to confirm real POS Profile name(s) or a picker screen. |
| **Dashboard** | | | | |
| M-020 | Feature | Dashboard home — KPIs (today's sales, total profit, low stock count, total products), Quick Actions, latest sale | Completed | Built from Figma node `1:419`, replacing the placeholder Home screen as the real post-login `/` route. Revenue split, stock alert, recent sales are mock (no list endpoint wired yet — M-080/M-110). Express Actions (New Sale, Scan Barcode) and Quick Pick items wire to the real Cart. |
| M-025 | Technical | Migrate bottom nav (`AppBottomNav`) to a `go_router` `StatefulShellRoute` | Future | Currently each tab is a separate pushed route with its own copy of the nav bar (simple, works, but full-screen rebuild on tab switch). Worth doing once Products/Invoices/Reports are real screens. |
| **Products** | | | | |
| M-030 | Feature | Product list — search, stock-status badges (in stock / low stock / out of stock), price | Completed | No Figma design exists for this screen — built in the established visual language (green #006948, card style) instead. Wired to real backend: `posapp.get_items` for list/search/category filter, `Item Group` resource for category chips. Tapping "+" adds straight to the real Cart. |
| M-040 | Feature | Add / edit product | Completed | Wired to real backend: `inventory.add_item` / `inventory.update_item` (confirmed by reading `inventory.py` — dedicated endpoints, not guessed). FAB "Add Product" on Products screen; tapping a product card (not the "+" add-to-cart button) opens Edit. Image upload now included: `image_picker` picks a photo, encoded as `data:image/...;base64,...` matching `handle_item_image`'s expected format (confirmed by reading that function). |
| M-050 | Feature | ~~Barcode/product scanning~~ | Merged into M-015 | Now built directly into the Cart screen instead of a separate task |
| **Purchases** | | | | |
| M-060 | Feature | Purchase invoices — list + create | Completed | No custom backend endpoint exists (unlike Cart/Products) — confirmed by listing `retail/retail/api/`, no purchase-specific file. Uses Frappe's standard `/api/resource/Purchase Invoice` REST directly. Reachable from Products screen's app bar icon (not a bottom-nav tab — this Figma's nav bar has Settings in that slot instead, see M-210). |
| M-070 | Feature | Suppliers — list + manage | Completed | Same standard-REST approach, `/api/resource/Supplier`. Combined with M-060 into one `PurchasesScreen` with an Invoices/Suppliers toggle, matching the earlier reference screenshot's combined Purchases+Suppliers layout. |
| **Sales Invoices** | | | | |
| M-080 | Feature | Sales invoices — list + quick create | Completed | "Quick create" already covered by Cart's checkout (M-015 → `invoice.save_invoice`). This is the list on top, via standard `/api/resource/Sales Invoice` (no plain-list endpoint exists in `invoice.py` — checked first). Dashboard's "Create Invoice" quick action now links here. |
| M-090 | Feature | Invoice payment status (paid / partially paid / unpaid) | Completed | Status badge (Paid/Partly Paid/Unpaid/Overdue/Draft, color-coded) + outstanding amount shown per row — both are standard `Sales Invoice` fields, no extra logic needed. |
| M-100 | Feature | Invoice PDF sharing | Completed | Standard Frappe `frappe.utils.print_format.download_pdf` endpoint (every doctype has this — not custom). Fetches PDF bytes via the authenticated `ApiClient`, shares via `share_plus`. Added `share_plus: ^10.1.2`. Fixed a build break: used `SharePlus.instance`/`ShareParams` (a newer API not present in the resolved package version) — switched to the long-stable `Share.shareXFiles()`. Also fixed `downloadPdfBytes` returning `List<int>` instead of the `Uint8List` `XFile.fromData` requires. |
| **Reports** | | | | |
| M-110 | Feature | Reports & analytics — period filter, summary cards, sales trend chart, profit margin | Completed | No report/analytics endpoint exists anywhere in the backend (checked all files in `retail/retail/api/`) — aggregates client-side from the same `Sales Invoice`/`Purchase Invoice` REST the Invoices/Purchases screens use. Sales trend is a hand-rolled bar chart (no charting package added, consistent with the rest of the app). Fine for one shop's data volume; would need a real server-side report if that changes. |
| **POS / Operational** | | | | |
| M-120 | Feature | ~~POS cart (sale/return/draft)~~ | Merged into M-015 | Split payment folded in per Ahmed's direction 2026-09-05 |
| M-130 | Feature | Shift open/close + reconciliation | Completed | Wired to real `shifts.py`: `check_opening_shift`, `get_opening_dialog_data`, `create_opening_voucher`, `get_shift_statistics`. Reachable from a Dashboard app bar icon (no bottom-nav slot, same reasoning as Purchases — M-060). |
| M-135 | Technical | Close Shift (create the "POS Closing Shift" doc) | Completed | The endpoint wasn't in `shifts.py` (where M-130's endpoints live) — it's on the doctype controller instead: `retail.retail.doctype.pos_closing_shift.pos_closing_shift.get_shift_summary` / `make_closing_shift_from_opening`, found by reading that file directly. Server requires the counted amount per payment method to match the expected amount exactly or it rejects the close outright — the UI shows expected amounts and surfaces the server's error verbatim on mismatch, doesn't try to work around it. |
| **Technical** | | | | |
| M-140 | Technical | Offline support | Future | Needs local cache/sync strategy decision |
| M-150 | Technical | CI (build/lint) for Flutter app | Future | Decide GitHub Actions workflow once app compiles |
| M-160 | Technical | Generate `android/`, `ios/`, `linux/` platform folders via `flutter create .` and commit them | In Progress | See HANDOFF.md — needed before the app runs on any real target |
| M-170 | Technical | Bench-config auto-detection for local dev (reads `sites/common_site_config.json` when running as Linux Desktop on the same machine as the bench) | Completed | `--dart-define=RETAIL_SUITE_BASE_URL=...` is the fallback for Android/iOS/Web (no `.env` — see HANDOFF.md Session 6) |
| **Account / Subscription (monthly app subscription, reachable from Settings)** | | | | |
| M-180 | Feature | First Launch Trial Dialog — "30 Days Free Trial" modal shown over the Dashboard | Completed | Design source: Figma `l2xLt83qATZvLGPblTsvDh`, node `1:234`. Built as `showFreeTrialDialog()` in `free_trial_screen.dart` — matches the design (info card, ACTIVE badge, "Don't show again" checkbox, Start Selling / Dismiss). Not yet wired to a real trigger (M-220) or shown anywhere in the app flow yet. |
| M-190 | Feature | Trial Expired & Restricted Sale — locks the app and shows an upgrade banner once the trial ends | Completed | Figma node `1:2`. Built as `showTrialExpiredSheet()` (bottom sheet — matches the design). The read-only Sales Invoices list behind it in the design is M-080's job, not duplicated here. |
| M-200 | Feature | Dashboard trial indicator — small "X days left" bar on the Dashboard itself | Completed | Figma node `1:422` (sub-node of `1:419`). `TrialIndicatorBar` widget now actually wired into the real Dashboard (M-020), not just standalone. |
| M-210 | Feature | Settings & Subscription screen — shop profile, subscription card (trial timer, usage limits), device/cashier tool tiles (printer, scanner, tax rates, backup) | Completed | Figma node `1:689`. Built at `/settings` (reachable from Home's settings icon). "Log Out Cashier Session" wired to the real `AuthController.logout()`; the 4 tool tiles (printer/scanner/tax/backup) are UI-only placeholders — none of those have a backend yet. |
| M-220 | Technical | Subscription status check (trial/expired/active) | Blocked | Ahmed: undecided (2026-09-05) — could be Crown Code's own server, or a Doctype on the customer's Frappe site. |
| M-230 | Technical | Monthly payment processing | Blocked | Ahmed: wants both external gateway (Stripe/Paymob/Fawry) AND in-app purchase (Apple/Google). Note: Apple App Store Guideline 3.1.1 may require in-app purchase to be offered as an option in some regions even alongside external payment — worth confirming before launch. |

**Type**: Feature / Enhancement / Bug / Requirement / Technical / Idea / Change Request / Documentation
**Status**: Planned / In Progress / Completed / Blocked / On Hold / Future / Rejected
