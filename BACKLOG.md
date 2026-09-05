# Retail Suite — Backlog

Tracking system for ideas/features/changes on the Retail Suite mobile app work, mirroring the Frappe Work backlog pattern. Every row is one item; scope only moves into active work once Ahmed marks it **Planned**.

| ID | Type | Title | Status | Notes |
|----|------|-------|--------|-------|
| M-001 | Feature | Flutter mobile app bootstrap (Android + iOS, single codebase) | In Progress | Architecture + auth + API client scaffold, this branch |
| M-002 | Feature | Auth (Frappe login via API key/secret or session) | In Progress | See `mobile/lib/core/api` |
| M-003 | Feature | Barcode/product scanning in mobile app | Planned | Reuse existing `barcode_scan.py` / `mobile_scan.py` endpoints |
| M-004 | Feature | POS cart (sale/return/draft) on mobile | Planned | Mirrors `retail-suite` Vue POS flows |
| M-005 | Feature | Shift open/close + reconciliation on mobile | Planned | Mirrors `shifts.py` |
| M-006 | Feature | Offline support | Future | Needs local cache/sync strategy decision |
| M-007 | Technical | CI (build/lint) for Flutter app | Future | Decide GitHub Actions workflow once app compiles |

**Type**: Feature / Enhancement / Bug / Requirement / Technical / Idea / Change Request / Documentation
**Status**: Planned / In Progress / Completed / Blocked / On Hold / Future / Rejected
