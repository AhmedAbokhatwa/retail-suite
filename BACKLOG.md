# Retail Suite — Backlog

Tracking system for ideas/features/changes on the Retail Suite mobile app work, mirroring the Frappe Work backlog pattern. Every row is one item; scope only moves into active work once Ahmed marks it **Planned**.

## Numbering convention
IDs go up in steps of 10 within each section (`M-010`, `M-020`, `M-030`...), on purpose — so a new idea that belongs *between* two existing items gets the number in between (e.g. something between M-030 and M-040 becomes `M-035`) instead of forcing a renumber of everything below it. If two things need to land at the same spot, suffix a letter (`M-035a`, `M-035b`).

## Backlog

| ID | Type | Title | Status | Notes |
|----|------|-------|--------|-------|
| **Auth** | | | | |
| M-010 | Feature | Login (Frappe session cookie) | In Progress | See `mobile/lib/core/api`, `mobile/lib/features/auth` |
| **Dashboard** | | | | |
| M-020 | Feature | Dashboard home — KPIs (today's sales, total profit, low stock count, total products), Quick Actions, latest sale | Planned | From reference screenshots Ahmed shared 2026-09-05 (store-overview style dashboard) |
| **Products** | | | | |
| M-030 | Feature | Product list — search, stock-status badges (in stock / low stock / out of stock), price | Planned | Same reference screenshots |
| M-040 | Feature | Add / edit product | Planned | Feeds the list above |
| M-050 | Feature | Barcode/product scanning | Planned | Reuse existing `barcode_scan.py` / `mobile_scan.py` endpoints; ties into Product list + POS cart |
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
| M-120 | Feature | POS cart (sale/return/draft) | Planned | Mirrors `retail-suite` Vue POS flows; not in reference screenshots but exists in current backend/web app |
| M-130 | Feature | Shift open/close + reconciliation | Planned | Mirrors `shifts.py` |
| **Technical** | | | | |
| M-140 | Technical | Offline support | Future | Needs local cache/sync strategy decision |
| M-150 | Technical | CI (build/lint) for Flutter app | Future | Decide GitHub Actions workflow once app compiles |
| M-160 | Technical | Generate `android/`, `ios/`, `linux/` platform folders via `flutter create .` and commit them | In Progress | See HANDOFF.md — needed before the app runs on any real target |
| M-170 | Technical | Bench-config auto-detection for local dev (reads `sites/common_site_config.json` when running as Linux Desktop on the same machine as the bench) | In Progress | `.env` remains the fallback for Android/iOS/Web |

**Type**: Feature / Enhancement / Bug / Requirement / Technical / Idea / Change Request / Documentation
**Status**: Planned / In Progress / Completed / Blocked / On Hold / Future / Rejected
