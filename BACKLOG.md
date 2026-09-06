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
| M-020 | Feature | Dashboard home — KPIs (today's sales, total profit, low stock count, total products), Quick Actions, latest sale | Planned | From reference screenshots Ahmed shared 2026-09-05 (store-overview style dashboard) |
| **Products** | | | | |
| M-030 | Feature | Product list — search, stock-status badges (in stock / low stock / out of stock), price | Planned | Same reference screenshots |
| M-040 | Feature | Add / edit product | Planned | Feeds the list above |
| M-050 | Feature | ~~Barcode/product scanning~~ | Merged into M-015 | Now built directly into the Cart screen instead of a separate task |
| **Purchases** | | | | |
| M-060 | Feature | Purchase invoices — list + create | Planned | Reference screenshots |
| M-070 | Feature | Suppliers — list + manage | Planned | Reference screenshots |
| **Sales Invoices** | | | | |
| M-080 | Feature | Sales invoices — list + quick create | Planned | Reference screenshots |
| M-090 | Feature | Invoice payment status (paid / partially paid / unpaid) | Planned | Reference screenshots |
| M-100 | Feature | Invoice PDF sharing | Planned | Reference screenshots |
| **Reports** | | | | |
| M-110 | Feature | Reports & analytics — period filter, summary cards, sales trend chart, profit margin | Planned | Reference screenshots |
| **POS / Operational** | | | | |
| M-120 | Feature | ~~POS cart (sale/return/draft)~~ | Merged into M-015 | Split payment folded in per Ahmed's direction 2026-09-05 |
| M-130 | Feature | Shift open/close + reconciliation | Planned | Mirrors `shifts.py` |
| **Technical** | | | | |
| M-140 | Technical | Offline support | Future | Needs local cache/sync strategy decision |
| M-150 | Technical | CI (build/lint) for Flutter app | Future | Decide GitHub Actions workflow once app compiles |
| M-160 | Technical | Generate `android/`, `ios/`, `linux/` platform folders via `flutter create .` and commit them | In Progress | See HANDOFF.md — needed before the app runs on any real target |
| M-170 | Technical | Bench-config auto-detection for local dev (reads `sites/common_site_config.json` when running as Linux Desktop on the same machine as the bench) | Completed | `--dart-define=RETAIL_SUITE_BASE_URL=...` is the fallback for Android/iOS/Web (no `.env` — see HANDOFF.md Session 6) |

**Type**: Feature / Enhancement / Bug / Requirement / Technical / Idea / Change Request / Documentation
**Status**: Planned / In Progress / Completed / Blocked / On Hold / Future / Rejected
