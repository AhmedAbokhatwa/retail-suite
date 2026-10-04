# Handoff Log — Retail Suite

Running session log for continuity between chats. Newest entry on top.

---

## Session 22 — 2026-09-06
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)
**Trigger:** Ahmed identified the exact root cause of the
`create_pos_profile` failure himself: POS Profile's own backend
validation rejects `insert()` with an empty `payments` table
("Payment methods are mandatory") — the old flow (create the profile
with no payments, then a separate `configure_payment_methods` call to
add them) could never have worked, since step one always failed first.

**Backend (`setup.py`):**
- `create_pos_profile` now takes `payment_methods` (a JSON list of
  retail-friendly names — "Cash", "Card", "Bank Transfer") and builds
  the `payments` child-table rows BEFORE calling `insert()`, in the
  same call that creates the profile.
- `_ensure_mode_of_payment(name, company)` now also sets up a proper
  per-company account mapping on the Mode of Payment's `accounts`
  child table (`Mode of Payment Account`: company + default_account),
  per Ahmed's explicit request — verified the exact child-table field
  names against `mode_of_payment.json`/`mode_of_payment_account.json`
  on erpnext's GitHub rather than guessing. Best-effort: if no
  matching Cash/Bank account is found for that company, the Mode of
  Payment is still created/reused without the mapping — `reqd: 0` on
  that field, so it never blocks setup from completing.
- `configure_payment_methods` kept as a standalone utility (e.g. for
  a future Settings screen to reconfigure payment methods later) but
  is no longer part of the main wizard flow.

**Flutter:**
- Wizard flow changed to match: the POS Profile step now just holds
  the entered name (`SetupWizardState.pendingPosName`) and advances —
  no backend call yet. The Payment Methods step's "Finish Setup" is
  what actually calls `create_pos_profile` (name + payment methods
  together) and then `complete_setup`.
- `_PaymentMethodsStep` retitled "How do your customers pay?" per
  Ahmed's exact wording — Cash and Card checked by default, Bank
  Transfer added as a third, unchecked option. No ERPNext terminology
  anywhere in this screen; the user only ever sees the three retail
  names.
- `resumeFor(company)` updated: if a POS Profile already exists for
  the company being resumed, payment methods were necessarily already
  attached (they're inseparable from creation now), so resuming just
  finalizes (`complete_setup`) instead of asking about payment methods
  again.

**Still Blocked:** M-340 (whole wizard vs. a real site) and M-354
(cross-company data isolation) — this session fixed a bug Ahmed found
by reading the code, not by running it; still needs an actual test.

---

## Session 21 — 2026-09-06
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

Ahmed laid out a real architectural gap: the app only had Login, with
no way for a brand-new business owner to create an account, and no
concept of a User owning/accessing multiple Companies (vs. "Company"
and "Customer" being conflated, which was also the root of the
Walk-in Customer issue from Session 18). Confirmed the shared-site
model via a clarifying question before touching code (M-350 series):
**one Frappe site hosts every Retail Suite customer** — not one site
per customer — so Company-level data isolation on that shared site is
now a real, critical concern, not a hypothetical.

**Backend — architecture shift:**
- `retail_setup.json`: `issingle` 1 → 0, added `autoname: field:company`.
  Was a site-wide singleton; is now one row per Company. Every
  function in `setup.py` that used to read `frappe.get_single("Retail
  Setup")` now takes an explicit `company` param and fetches/creates
  that Company's row.
- Isolation between Companies is Frappe's own **User Permission**
  mechanism on the Company doctype — not a custom table. Verified via
  `permissions.py` and `has_user_permission()` directly (no obvious
  role-based bypass found there), and chose to grant new accounts
  Sales Manager/Stock Manager/Purchase Manager, deliberately
  **excluding System Manager/Administrator** (those have broader
  visibility in ERPNext that's harder to fully trust with User
  Permission scoping without a live test). Flagged prominently as
  **M-354, still unverified against a real site** — this needs an
  explicit two-account test before any real second customer is
  onboarded.
- New `retail/retail/api/account.py`: `create_account` (new Frappe
  User, password policy enforced normally, not bypassed),
  `get_my_companies` (queries User Permission for the current user),
  `invite_user_to_company`. **Caught and fixed a real hole in my own
  first draft before it ever ran**: `invite_user_to_company` had no
  check that the *caller* actually belongs to the company they're
  inviting someone into — any authenticated user could have granted
  anyone access to any Company on the shared site just by knowing its
  name. Fixed with an explicit `User Permission` existence check on
  the caller first.
- `create_company` now also calls
  `frappe.permissions.add_user_permission("Company", ..., frappe.session.user)`
  right after creating/resolving the Company, so the creator gets
  access to their own store without a separate invite step.
- POS Profile names are `autoname: Prompt` (global, not scoped) —
  since two unrelated Companies on this shared site could both want a
  "Main POS", `create_pos_profile` now scopes the name
  (`"{pos_name} - {company_abbr}"`) if the plain name is already taken.

**Flutter — new `features/account/`:**
- `LandingScreen` (Get Started / Log in) is now the first thing an
  unauthenticated user sees — replaces going straight to Login.
- `CreateAccountScreen`: calls `account.create_account`, then reuses
  the existing, already-working `AuthController.login()` with the
  same credentials rather than inventing a second way to establish a
  session.
- `CompanyPickerScreen`: shown when an account has more than one
  Company; "Add Store" starts a fresh wizard for one more.
- `CompanyFlowController` (`setup_provider.dart`, replacing the old
  single-site-status cache entirely): after login, decides
  needsFirstCompany / needsPicker / needsSetupResume / ready. Also
  owns `PosConfig` population now (was the router's job before) —
  happens whenever a Company with complete setup becomes the active
  one: on login, on picking a store, on finishing the wizard, or on
  "Switch Store".
- `SetupWizardController` gained `resumeFor(company)`: fetches that
  company's saved progress and jumps to the right step instead of
  re-asking already-answered questions — a real instance of the
  idempotency/resumability the original spec asked for, now exercised
  for real instead of just "retrying the same step is safe".
- `router.dart` rewritten around `CompanyFlowController` instead of a
  boolean "setup complete" flag; added `/landing`, `/create-account`,
  `/company-picker` routes.
- `settings_screen.dart`: added **"Switch Store"**, explicitly
  separate from **"Log Out"** — per Ahmed's direction, leaving one
  Company's context is never the same action as ending the Account's
  session.

**Still Blocked:** M-340 (whole wizard, not run against a real site)
and the new M-354 (cross-company data isolation, not verified either)
are the two things that matter most right now — everything else in
this session is code-complete but unexercised.

---

## Session 20 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)
**Trigger:** Ahmed diagnosed a real auth bug from first real testing.

`AuthService.isLoggedIn` only checked whether `SecureStorage` had a
stored cookie — not whether that session was still valid on the
server. A stale/expired cookie (Frappe restarted, session revoked,
etc.) was read as "authenticated", so the router treated the user as
logged in and immediately called `get_setup_status`, which came back
403 since the session was actually dead. The user saw an
authenticated-looking app that failed on the very first real API call.

**Fixed**, exactly per Ahmed's proposed flow: `isLoggedIn` now calls
`frappe.auth.get_logged_user` (the endpoint was already defined as
`AppConfig.loggedUserPath` from Session 1, just never wired to
anything) and only reports "logged in" if that returns a real
username, not "Guest" — Frappe's own signal for an invalid session.
Any failure to confirm (403, network error, "Guest") clears the stale
cookie via `SecureStorage.clear()`, so the app lands cleanly on Login
instead of limping along in a false-authenticated state that fails on
the next real request.

No architecture change needed — `auth_provider.dart`'s
`AuthController._bootstrap()` already just calls `_authService.isLoggedIn`
and branches on the result, so fixing the one method fixed the whole
flow, as Ahmed correctly scoped it.

---

## Session 19 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

Self-review pass on `setup.py` after Session 18's fixes, looking for
the same class of bug Ahmed caught (something scoped globally/to the
wrong owner that should be scoped to the Company). Found one:
`_default_price_list()` used `frappe.db.get_default("currency")` (the
site's global default) instead of the Company's actual currency, and
would silently reuse an existing "Standard Selling" Price List even
if its currency didn't match — Price List.currency is required
(verified via price_list.json), and a mismatch would force currency
conversion onto every POS sale through that profile.

Fixed: `_default_price_list(currency)` now takes the Company's real
`default_currency`, and only reuses "Standard Selling" if its
currency actually matches; otherwise creates a currency-specific list
(`"Standard Selling - EGP"`, etc.) — same scoping principle as the
Walk-in Customer fix, applied consistently rather than one-off.

**Where things actually stand:** the Setup Wizard's backend logic has
now had two rounds of review (Ahmed's + this self-review) beyond the
original build, with every ERPNext field requirement checked against
real source rather than assumed. Everything in BACKLOG.md is
Completed except M-220/M-230 (subscription, Blocked on Ahmed) and
M-340 (Blocked — nothing has run against a real site yet). The
remaining real uncertainty is entirely in that last category: does
this actually work end to end on Ahmed's bench. That can only be
resolved by running it, not by more code review here.

---

## Session 18 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

Ahmed reviewed Session 17's setup code and caught two real bugs in
`_ensure_default_customer` before any live testing:

1. The Walk-in Customer was a single record named literally
   `"Walk-in Customer"`, checked/reused by that exact name — meaning
   if this setup ever ran for a second Company on the same site, it
   would either collide or get silently reused across companies. Users
   of Retail Suite are staff/cashiers/managers working the same
   store's data, not "customers" — and the walk-in customer belongs to
   the Company/store, not to whichever user happened to run the
   wizard. Fixed: named `f"Walk-in Customer - {company_abbr}"`, unique
   per company.
2. `customer_group` fell back to the literal string `"All Customer
   Groups"` when Selling Settings had no default — but that's the
   Customer Group tree's ROOT node (`is_group=1`), and confirmed by
   reading `customer.py` directly, `Customer.validate_customer_group()`
   explicitly throws ("Cannot select a Group type Customer Group") if
   you try to assign a group-type node to a real Customer. This would
   have failed the very first time Selling Settings' customer_group
   was actually empty (checked: it defaults to empty on a fresh site,
   so this was going to fire on essentially every real run, not an
   edge case). Fixed with a new `_ensure_leaf_customer_group()`: reuses
   the "Individual" leaf group most ERPNext sites already have from
   default records, creates it under the tree root otherwise.

Also confirmed (same GitHub-source-reading approach as everything else
in this feature) that Territory has no equivalent group-type
restriction in `customer.py`, so the existing "All Territories"
fallback for `territory` is fine as-is — didn't touch it.

**Still Blocked (M-340):** none of this has run against a real site
yet. These were real bugs caught by review, not by testing — still
need Ahmed to actually run the fresh-install flow.

---

## Session 17 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

Implemented the full first-run Setup Wizard (M-300 series) per Ahmed's
detailed spec, replacing the hard-coded `'Default'` POS Profile /
`'Walk-in Customer'` constants that were causing
`LinkValidationError: Could not find POS Profile: Default`.

**Backend (new, in `retail` app source — needs `bench migrate` after pull):**
- `retail/retail/doctype/retail_setup/` — new singleton doctype
  ("Retail Setup"): company, warehouse, pos_profile, default_customer,
  price_list, payment_methods (JSON), setup_complete flag. This is the
  backend source-of-truth the spec asked for — not local storage.
- `retail/retail/api/setup.py` — `get_setup_status`, `get_retail_setup`,
  `create_company`, `create_warehouse`, `create_pos_profile`,
  `configure_payment_methods`, `complete_setup`. Every create_* checks
  the Retail Setup singleton first, then checks for an existing record
  by name/filters, before creating anything — safe to retry after a
  crash/lost connection without duplicating Companies/Warehouses/POS
  Profiles/Mode of Payments.
- **Important schema fix found while building this**: POS Profile
  requires `write_off_account` and `write_off_cost_center` (verified
  via `pos_profile.json` on erpnext's GitHub — no local ERPNext source
  in this repo to check against), which only exist on a Company if it
  has a Chart of Accounts. Fixed by setting
  `create_chart_of_accounts_based_on: "Standard Template"` on Company
  creation, then reading `company.write_off_account` /
  `company.cost_center` back into the POS Profile. Also verified
  Customer/Warehouse/Mode of Payment/POS Payment Method required
  fields the same way (this app's own doctypes) rather than guessing
  from memory — general ERPNext schema knowledge can be stale.

**Flutter (`features/setup/`):**
- `setup_models.dart`, `setup_service.dart` — thin wrapper over the
  API above.
- `setup_provider.dart` — `ensureSetupStatusLoaded()` caches the
  status fetch (the router's `redirect` fires on every navigation, so
  this avoids refetching every time) and populates `PosConfig` as a
  side effect once setup is known complete.
- `setup_wizard_controller.dart` + `setup_wizard_screen.dart` — 6-step
  wizard (Welcome/Company/Warehouse/POS Profile/Payment Methods/
  Complete), each step calling its backend function and only
  advancing on success; errors shown inline, retry doesn't duplicate
  anything (backend idempotency, not client-side tricks).
- `pos_config.dart` rewritten: was `const String defaultPosProfileName
  = 'Default'`, now a mutable holder (`PosConfig.update(...)`) set
  once by the router right after `get_setup_status` resolves. Kept
  the same top-level getter names (`defaultPosProfileName`,
  `defaultCustomerName`) so Cart/Products/Shifts services barely
  needed to change — just the one default-parameter-value spot in
  `shift_service.dart` (Dart requires const defaults, a getter isn't
  one).
- `router.dart`: authenticated users now go through a setup-status
  gate before reaching any other route — incomplete setup forces
  `/setup`, complete setup skips it. Cache + `PosConfig` cleared on
  logout so a different account doesn't briefly see stale config.
- `shifts_screen.dart`'s Open Shift form now pre-selects the
  configured Company and shows POS Profile/Warehouse read-only,
  per the spec's acceptance criteria.

**Explicitly NOT done / simplified, flagged as M-340:**
- Nothing here has been run against a real Frappe site — no bench/
  live-site access in this environment. The Python was written
  against erpnext's actual current schema (verified via GitHub, not
  guessed), but that's not the same as it actually working end to end.
  This needs Ahmed to run the real fresh-install flow.
- Country/currency are free-text fields in the wizard, not pickers —
  matches the pragmatic choice already made for Products' category
  field.
- Payment methods are Mode of Payment records with no default account
  mapping per company — fine for saving/submitting a Sales Invoice,
  but full accounting reconciliation (Payment Entry) would need that
  set up later.
- Multiple cashiers/roles/permissions/multiple POS terminals — spec
  explicitly said these are future scope, not MVP.

---

## Session 16 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)
**Trigger:** first real build attempt on Ahmed's machine (Android via
Gradle) — two compile errors in `invoices_screen.dart`.

**My mistake:** `_sharePdf()` used `SharePlus.instance.share(ShareParams(...))`,
a newer share_plus API that isn't present in whatever version actually
resolved from `share_plus: ^10.1.2` — I wrote it from general
knowledge of the package without verifying against the resolved
version, since there's no pub.dev access in this environment to check.

**Fixed:**
- Switched to `Share.shareXFiles([XFile.fromData(...)], subject: ...)`
  — the long-stable API across share_plus 6.x through 10.x, safer bet
  without being able to pin/verify the exact resolved version here.
- `InvoiceListService.downloadPdfBytes()` was typed to return
  `List<int>`, but `XFile.fromData` requires `Uint8List` specifically
  — dio's `ResponseType.bytes` actually returns a `Uint8List` at
  runtime, the declared return type just didn't say so. Fixed with
  `Uint8List.fromList(...)`.

This is the first real compile feedback from an actual build — expect
more small fixes like this as Ahmed works through `flutter pub get` +
build on his machine, since none of this has been compiled here.

---

## Session 15 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

Closed both remaining gaps Ahmed asked for.

**M-040 image upload:** added `image_picker`. `ProductEditScreen` now
has a tappable photo box (existing image shown in edit mode); on
save, the picked file is read as bytes and base64-encoded into
`data:image/<ext>;base64,<...>`, matching exactly what
`inventory.py`'s `handle_item_image` expects (confirmed by reading
that function, not guessed at). `ProductEditService.addItem`/
`updateItem` gained an `imageDataUri` param.

**M-135 close shift — turned out NOT to be blocked, just misfiled.**
I'd searched `shifts.py` for a close endpoint in Session 14 and found
nothing, but the real one lives on the `pos_closing_shift` doctype
controller instead: `get_shift_summary` (expected amount per payment
method, computed server-side from every sale/payment on the shift)
and `make_closing_shift_from_opening` (does the actual close). Found
by reading `retail/retail/doctype/pos_closing_shift/pos_closing_shift.py`
directly.

Important behavior confirmed from that file: the server computes
`expected = opening_amount + expected_amount` per mode of payment and
requires the cashier's counted `closingBalance` to match it exactly —
`frappe.throw`s otherwise, no partial/variance close allowed. Built
`close_shift_screen.dart` accordingly: shows expected total per
payment method, pre-fills the input with it (editable), and surfaces
the server's error message verbatim if the count doesn't match rather
than trying to interpret or work around it.

**BACKLOG status: every single item is now Completed except M-220/
M-230 (subscription status + payment), which stay Blocked on Ahmed's
decisions about the actual mechanism.**

**Still not verified:** no pub.dev/build access here — none of this
has been compiled or run. Ahmed running `flutter pub get` + `flutter
run` on his machine is the next real step.

---

## Session 14 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

Built the last two BACKLOG screens: Shifts (M-130) and Reports
(M-110). **All 5 bottom-nav tabs are now real screens** — no more
"coming soon" placeholders anywhere in the nav.

**Shifts (M-130):**
- Checked `shifts.py` fully first. Real endpoints exist for
  checking/opening/viewing shifts (`check_opening_shift`,
  `get_opening_dialog_data`, `create_opening_voucher`,
  `get_shift_statistics`) — wired all four.
- No "close shift" endpoint exists anywhere in the file. Logged as
  **M-135** (Blocked) rather than guessing a payload — ERPNext's POS
  Closing Shift normally needs a payment-reconciliation table computed
  from the opening shift, not something to fabricate. The Close Shift
  button shows an honest "not available yet" message.
- Reachable from a Dashboard app bar icon (no bottom-nav slot, same
  reasoning as Purchases in Session 12).

**Reports (M-110):**
- No report/analytics endpoint exists anywhere in `retail/retail/api/`
  (checked every file). `reports_service.dart` aggregates client-side
  from the same `Sales Invoice`/`Purchase Invoice` REST the Invoices/
  Purchases screens already use — sums per period, groups sales by day.
- `reports_screen.dart`: Today/Week/Month/All Time period chips,
  summary cards (Total Sales, Total Purchases, Net Profit, Profit
  Margin), and a hand-rolled bar chart for the sales trend (no
  charting package added — consistent with everything else built this
  way in this app).
- Wired `/reports` into the router + `AppBottomNav`.

**Backlog status: every M-0xx/M-1xx item is now Completed except
M-040's image-upload gap, M-135 (close shift), and M-220/M-230
(subscription status + payment, both Blocked on Ahmed's decisions).**

**Still not verified:** no pub.dev/build access here — none of this
has been compiled or run. Next real step is Ahmed running
`flutter pub get` + `flutter run` and reporting back what breaks.

---

## Session 13 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

Built Sales Invoices: list (M-080), payment status (M-090), PDF
sharing (M-100). Checked `invoice.py` first — no plain "list all
invoices" endpoint exists (`get_draft_invoices` needs a POS Opening
Shift, `get_outstanding_invoices` needs company/currency), so used
standard `/api/resource/Sales Invoice` REST for the list, same pattern
as Purchases/Suppliers. "Quick create" in M-080's title is already
covered — Cart's checkout (M-015) is what actually creates a Sales
Invoice via `invoice.save_invoice`; this is the list view on top.

- `invoice_list_service.dart`: `listInvoices()` (standard REST) +
  `downloadPdfBytes()` (Frappe's standard
  `frappe.utils.print_format.download_pdf` — every doctype has this
  for free, not custom).
- `invoices_screen.dart`: search by customer, status badges (Paid/
  Partly Paid/Unpaid/Overdue/Draft, color-coded), outstanding amount
  shown in red when > 0, share icon per row.
- Added `share_plus: ^10.1.2` for the actual PDF sharing (downloads
  bytes via the authenticated `ApiClient`, then `Share.shareXFiles`
  with `XFile.fromData` — no temp file/path_provider needed).
- Wired `/invoices` into the router + `AppBottomNav`'s Invoices tab
  (previously "coming soon"). Also wired Dashboard's "Add Product"
  and "Create Invoice" quick actions to their now-real screens
  (M-040/M-080) instead of snackbars.

**Still not done:** Reports (M-110), Shifts (M-130), M-220/M-230
(Blocked on Ahmed). No pub.dev/build access here — none of this
compiled or run yet.

---

## Session 12 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

Built Purchases (M-060) + Suppliers (M-070) as one combined screen.
Checked `retail/retail/api/` first — no `purchase.py`/`supplier.py`
exists, unlike Cart/Products which had dedicated `posapp`/`inventory`
endpoints. Used Frappe's standard `/api/resource/<Doctype>` REST
directly instead (`Purchase Invoice`, `Supplier`) — the normal way to
work with a doctype that has no bespoke endpoint.

- `purchase_service.dart`: `listSuppliers()`, `createSupplier()`,
  `listPurchaseInvoices()`, `createPurchaseInvoice()`.
- `purchases_screen.dart`: single screen, `SegmentedButton` toggles
  between an Invoices list and a Suppliers list; FAB adapts
  ("Create Invoice" / "Add Supplier") to whichever tab is active.
- `create_purchase_invoice_screen.dart`: supplier dropdown + item
  search (reuses `productSearchServiceProvider` — same search Cart
  uses) + line list + total, posts to `Purchase Invoice`.
- `add_supplier_screen.dart`: simple name/phone form, posts to
  `Supplier`.

**Navigation note:** this Figma's bottom nav is Dashboard/Products/
Invoices/Reports/Settings — no Purchases slot (an earlier reference
screenshot set had one instead of Settings, but the actual design we
built from doesn't). Rather than force a 6th tab or drop Settings,
Purchases is reachable from an icon in the Products screen's app bar
and pushed via `Navigator`, not a root `go_router` route.

**Still not done:** Sales Invoices (M-080/090/100), Reports (M-110),
Shifts (M-130), M-220/M-230 (Blocked on Ahmed). No pub.dev/build
access here — none of this compiled or run yet.

---

## Session 11 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

Built Add/Edit Product (M-040), wired to real backend — confirmed
`retail.retail.api.inventory.add_item` / `update_item` exist and are
built for exactly this (read `inventory.py` before writing any code,
not guessed).

- `product_edit_service.dart`: `addItem()` / `updateItem()` posting
  `item_data` JSON to those two endpoints.
- `product_edit_screen.dart`: one screen, two modes — `existing: null`
  = Add, `existing: <CartItem>` = Edit. Fields: name, category (item
  group — free text for now, must match an existing group exactly;
  no group picker yet), price, UOM.
- Wired into `products_screen.dart`: a FAB opens Add; tapping a
  product card body (not the "+" add-to-cart circle) opens Edit for
  that item. Both refresh the list on successful save.

**Known gap:** image upload isn't built — both backend endpoints
accept a base64 `image` field, but there's no image picker UI yet.
Category field is free text, not a dropdown from `itemGroups()` (the
Products screen already fetches that list for the filter chips, just
not reused here yet) — worth doing as a small follow-up.

**Still not done:** M-220/M-230 (subscription status + payment,
Blocked on Ahmed), Purchases/Invoices/Reports/Shifts. No pub.dev/
build access here — none of this compiled or run yet.

---

## Session 10 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

Built the Products screen (M-030), wired to real backend data — no
Figma design exists for this one (the shared file only had Dashboard/
Trial/Settings), so it's built in the same visual language established
in those (green #006948, card style) rather than guessed from scratch.

- `features/products/products_screen.dart`: search bar, category
  filter chips, 2-column product grid with stock-status badge (In
  Stock / Low Stock / Out of Stock, derived from `actual_qty`), "+"
  button adds straight to the real Cart via `cartControllerProvider`.
- `product_search_service.dart` extended: `list({query, itemGroup})`
  (empty query is valid here, unlike Cart's `search()`) and
  `itemGroups()` (standard `Item Group` REST resource list) added
  alongside the existing `search()` Cart uses — confirmed
  `posapp.get_items` also returns `actual_qty`, `item_group`, `image`
  by reading `posapp.py` again, so none of this is guessed.
- `CartItem` gained optional `actualQty`/`itemGroup`/`imageUrl` fields
  (display-only, don't affect any cart math) so Products and Cart can
  share one model instead of two near-duplicates.
- `/products` wired into the router and into `AppBottomNav`'s
  Products tab (previously a "coming soon" snackbar).

**Still not done:** M-040 (add/edit product), M-220/M-230
(subscription status + payment, Blocked on Ahmed), Purchases/
Invoices/Reports/Shifts. No pub.dev/build access here — none of this
compiled or run yet.

---

## Session 9 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

Built the real Dashboard (M-020) from Figma node `1:419` and made it
the actual post-login landing screen — replaced the old placeholder
`HomeScreen` entirely, `/` now routes to `DashboardScreen`.

- `features/dashboard/dashboard_screen.dart`: header (shop name,
  scan icon → Cart, avatar), `TrialIndicatorBar` (now actually wired
  in, not just standalone — M-200 done for real), today's revenue
  card with Cash/Card split, stock alert banner, Express Actions grid
  (New Sale + Scan Barcode → real `/cart`; Add Product + Create
  Invoice → snackbar "coming soon", since M-040/M-080 don't exist
  yet), Quick Pick fast keys (tapping adds a real `CartItem` to the
  real cart via `cartControllerProvider` — genuine integration, not
  just visual), Recent Sales list (mock — no list endpoint wired,
  that's M-080/M-110's job).
- `app/bottom_nav.dart`: shared 5-tab bottom nav (Dashboard/Products/
  Invoices/Reports/Settings) matching the design. Products/Invoices/
  Reports show a "coming soon" snackbar since those screens don't
  exist yet; Dashboard and Settings actually navigate. Added to both
  Dashboard and Settings screens. Logged as **M-025** (Future): this
  approach rebuilds the whole screen per tab switch since each tab is
  a separately pushed route — a `StatefulShellRoute` would avoid that,
  worth doing once Products/Invoices/Reports are real.
- Removed the "Preview: Free Trial Dialog / Trial Expired Sheet"
  buttons that lived on the old placeholder Home — no longer needed
  now that there's a real Dashboard; those dialogs still exist and
  work (`showFreeTrialDialog`/`showTrialExpiredSheet`), just not
  wired to a real trigger yet (M-220, still Blocked).

**Still not done:** M-220/M-230 (subscription status + payment)
Blocked on Ahmed's decisions. Products/Invoices/Reports screens not
built. No pub.dev/build access here — none of this compiled or run
yet.

---

## Session 8 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

Ahmed connected the Figma MCP connector and shared a Figma file
(`l2xLt83qATZvLGPblTsvDh`) that turned out to have 4 full screens for
the trial/subscription flow — more than the "2 screens" it looked
like from Rocket's earlier summary. Built all 4, pulling real design
context (`get_design_context`) per screen rather than guessing:

- **M-180** — First Launch Trial Dialog (node `1:234`) → `showFreeTrialDialog()`
  in `free_trial_screen.dart`. Modal with trial status/days-left/end-date
  info card, "Don't show again" checkbox, Start Selling / Dismiss.
- **M-190** — Trial Expired & Restricted Sale (node `1:2`) → `showTrialExpiredSheet()`
  in `trial_expired_screen.dart`. Bottom sheet with expired badge,
  feature-preserved checklist, Upgrade Plan / View Existing Records.
  The read-only Sales Invoices list behind it in the design is M-080's
  job — not duplicated here.
- **M-200** — Dashboard trial indicator (sub-node `1:422` of `1:419`)
  → standalone `TrialIndicatorBar` widget. Not wired into a Dashboard
  yet since M-020 hasn't started — drop it in once that screen exists.
- **M-210** — Settings & Subscription screen (node `1:689`) →
  `SettingsScreen` at `/settings`, reachable from Home's new settings
  icon. Shop profile card, subscription card (current plan, trial
  timer, Products/Invoices usage meters, Upgrade Plan), 4 device/
  cashier tool tiles (all UI-only placeholders — no backend behind
  printer/scanner/tax/backup yet). "Log Out Cashier Session" is wired
  to the real `AuthController.logout()`, not mocked.

**Approach for all 4:** colors/text/spacing pulled directly from
Figma's design context per node; icons swapped from the design's SVGs
to Material `Icons.*` to match how the rest of this app already does
it (cart_screen.dart, login_screen.dart) — no separate SVG asset
pipeline was introduced.

Replaced the placeholder versions of `free_trial_screen.dart` /
`trial_expired_screen.dart` I'd written from general knowledge in an
earlier, never-committed session — those were guesses before the real
design existed; this session's versions are the real ones.

Extended `subscription_state.dart`'s `SubscriptionInfo` with usage
limits (`productsUsed/Limit`, `invoicesUsed/Limit`) and a trial-end
date label, all still mock data per M-220.

Home screen now has: a settings icon (→ `/settings`), and two labeled
preview buttons for the trial dialog/sheet (explicitly NOT real
triggers — M-220 still decides when these actually fire).

**Still not done:** M-220 (real status check) and M-230 (payment
processing) remain Blocked on Ahmed's decisions. Device/cashier tool
tiles in Settings are inert placeholders. No pub.dev/build access
here — none of this has been compiled or run yet.

---

## Session 7 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

Built M-015 (POS Cart screen) for real, under `mobile/lib/features/cart/`:
- `cart_item.dart`, `cart_state.dart` — model + immutable state (items,
  discount, payment method incl. split, computed subtotal/total).
- `cart_provider.dart` — Riverpod `CartController` (add/update/remove
  item, set discount/payment, checkout).
- `product_search_service.dart` — calls the real backend:
  `retail.retail.api.posapp.get_items` (confirmed via reading
  `posapp.py`; it auto-detects barcode vs item-code vs text search
  server-side via `resolve_pos_search`, so a scanned barcode and a
  typed search both just go through this one call).
- `cart_service.dart` — checkout calls `retail.retail.api.invoice.save_invoice`
  (confirmed via reading `invoice.py`) with `payments: [{mode_of_payment,
  amount}, ...]`, matching Cash/Card/Split directly. Deliberately targets
  `save_invoice` (draft) rather than `submit_invoice` (final submit) —
  submit_invoice pulls cost_center/warehouse/tax settings from the POS
  Profile and enforces partial-payment rules, safer to get a correct
  draft landing first and treat final submit as an explicit follow-up.
- `barcode_scan.dart` — camera scanner via `mobile_scanner`, with a
  manual-entry dialog fallback on platforms it doesn't support
  (Linux/Windows desktop — checked via `defaultTargetPlatform`, not
  `dart:io Platform`, so it stays Web-safe too).
- Wired into `app/router.dart` at `/cart`; Home screen now has an
  "Open Cart" button instead of a placeholder message.
- Added `mobile_scanner: ^5.2.3` to `pubspec.yaml`.

**Known gap, tracked as M-016 (blocked on Ahmed):** `posapp.get_items`
needs the *full* POS Profile document server-side, not just a name —
fetched via the standard Frappe REST resource endpoint
(`GET /api/resource/POS Profile/<name>`). There's no profile/customer
picker UI yet, so `pos_config.dart` hardcodes placeholders
(`defaultPosProfileName = 'Default'`, `defaultCustomerName = 'Walk-in
Customer'`) — these need to match something real in Ahmed's site, or
this needs a proper picker before search/checkout will actually work
end to end.

**Not verified:** no pub.dev/build access here, so none of this has
been compiled or run — needs `flutter pub get` + a real test on
Ahmed's machine (Desktop is easiest, per the CORS/KVM history above).

---

## Session 6 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)
**Trigger:** Ahmed ran `flutter run -d web-server ... --dart-define=RETAIL_SUITE_BASE_URL=...`
and got a build failure: `unable to find directory entry ... assets/`
and `No file or variants found for asset: .env`.

**Root cause — a real regression I introduced in Session 3, my mistake:**
- Switching to `flutter_dotenv` silently dropped `--dart-define` support
  entirely, so the flag Ahmed was passing was being ignored even when
  the build succeeded.
- Worse: `flutter_dotenv` requires `.env` to be declared under
  `pubspec.yaml`'s `assets:` and to physically exist on disk at BUILD
  time, on every platform — including Desktop, where the value isn't
  even needed (bench auto-detect covers it). A missing `.env` (or the
  never-committed empty `assets/` directory, since git doesn't track
  empty dirs) breaks the build outright, before any Dart code runs —
  not something a try/catch in `main.dart` could ever have caught.

**Fixed — removed `.env`/`flutter_dotenv` entirely:**
- `AppConfig` resolution is now: (1) `--dart-define=RETAIL_SUITE_BASE_URL=...`
  (works everywhere, standard Flutter mechanism, no file needed) then
  (2) bench auto-detect (Desktop only, unchanged from Session 4).
- Removed `flutter_dotenv` from `pubspec.yaml`, removed the `assets:`
  block entirely (nothing else uses it), deleted `.env.example`.
- `mobile/.gitignore` no longer needs an `.env` rule; kept the
  `!README.md` override from Session 4's root-`.gitignore` fix.
- `mobile/README.md` rewritten: dart-define instructions per platform
  instead of `.env` setup steps.

**Still not done:** POS Cart (M-015) not built yet — this session was
entirely a build-blocking regression fix. Platform folders (M-160)
already generated on Ahmed's machine via `flutter create .`, being
merged into the branch separately (see the `.gitignore` conflict
resolution a few messages back).

---

## Session 5 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

Ahmed asked for a POS/Cart screen mockup matching the design rhythm of
the reference screenshots, then directed: fold barcode scanning and
split payment directly into the Cart screen itself, and make this the
first task after Auth (ahead of Dashboard/Products/etc.).

- Shared a mockup in chat (cart list, scan-or-search bar with barcode
  built in, subtotal/discount/total, Cash/Card/Split payment tabs,
  checkout). Saved a static copy at `mobile/design/pos_cart_mockup.html`
  for reference.
- **BACKLOG.md reshuffled**: new `M-015` inserted right after `M-010`
  (Auth) — this is the numbering convention (gaps of 10) doing exactly
  what it's for. `M-015` merges the old `M-050` (barcode scanning) and
  `M-120` (POS cart) into one screen; both old rows kept in the table
  but marked "Merged into M-015" rather than deleted, so the history
  of the decision isn't lost.
- **Build order is now**: Auth (M-010, code done, untested — see
  device/emulator blockers below) → **POS Cart w/ barcode + split
  payment (M-015, next up)** → Dashboard → Products → Purchases →
  Invoices → Reports → Shifts.

**Still not done:** platform folders (M-160) still need `flutter
create .` run + committed on Ahmed's machine before any of this can
actually run; no pub.dev access here to verify packages.

---

## Session 4 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)

**1) Bench config auto-detection (Ahmed was right to push back on `.env`-only):**
- Added `mobile/lib/core/config/bench_config_reader_{io,stub}.dart`
  (conditional import, `dart.library.io`). On Desktop, searches upward
  from the working directory for `sites/common_site_config.json` and
  reads `webserver_port` from it directly — since this project lives
  inside the bench's own `apps/` folder on the same machine, that file
  really is on the same disk. Returns null (falls through to `.env`)
  on Web, and naturally on Android/iOS too since there's no bench
  filesystem inside a phone sandbox.
- `.env` is now only needed for Android/iOS/Web.

**2) BACKLOG.md restructured** around the 5 screens from the reference
screenshots Ahmed shared (Dashboard, Products, Purchases, Invoices,
Reports) plus the existing POS/Shifts items. IDs now use gaps of 10
per section (M-010, M-020...) specifically so a new feature can be
inserted between two existing ones without renumbering everything —
convention documented at the top of BACKLOG.md itself.

**3) Found and fixed a recurring bug on my end:** `mobile/README.md`
kept vanishing from every commit despite being created and `git add`ed
— traced it to the *repo's own root `.gitignore`* having a bare
`README.md` rule that silently excludes it from any folder, mine
included. Fixed with a `!README.md` override in `mobile/.gitignore`.
If a file I create keeps disappearing from a diff, check `git
check-ignore -v <path>` first — this cost a few sessions of silent
data loss before I found it.

**Still not done:** same as before — POS/Products/Purchases/Invoices/
Reports/Shifts screens (now itemized in BACKLOG.md); `android/`,
`ios/`, `linux/` platform folders still need `flutter create .` run
on Ahmed's machine and committed (M-160); package fetch/build not
verified here (no pub.dev access).

---

## Session 3 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)
**Trigger:** Ahmed wanted config to come from a file (like the bench's
`common_site_config.json`) instead of typing `--dart-define` every run.

**Clarified:** the Flutter app can't literally read
`sites/common_site_config.json` — it runs on a phone/emulator/browser,
a different machine (or network namespace) from the bench process, so
there's no filesystem access to it. `.env` is the practical
equivalent: a small client-side file with just the setting the app
needs (the base URL).

**Changed:**
- Added `flutter_dotenv`; `AppConfig.baseUrl` now reads from `.env`
  at startup instead of `--dart-define` or a hardcoded constant.
- Added `mobile/.env.example` with the three likely URLs pre-written
  (Android emulator `10.0.2.2`, physical device LAN IP, iOS simulator
  `127.0.0.1`), derived from the real `webserver_port: 8001` Ahmed
  shared. `.env` itself is git-ignored (per-machine).
- `main.dart` now loads `.env` before deciding whether config is
  present; still fails with a clear on-screen message if missing.
- `mobile/README.md` recreated (was lost before being committed in
  Session 2 — my mistake, re-added here) with corrected setup steps
  and a note that the bench's current `allow_cors` only covers the
  Vite port (5173), not a Flutter Web dev port.

**Still not done:** same as before (POS/cart, scanning, shifts;
package fetch/build not verified — no pub.dev access here).

---

## Session 2 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap` (same PR #36)
**Trigger:** Ahmed ran the app, no emulator attached so `flutter run` fell
back to Chrome, hit `Cross-Origin Request Blocked` calling
`https://your-site.example.com` (the old placeholder default).

**Root causes (two, stacked):**
1. `AppConfig.baseUrl` had a fake placeholder default, so running
   without `--dart-define=RETAIL_SUITE_BASE_URL=...` silently called a
   domain that doesn't exist, instead of failing loudly.
2. Even with the real URL, Flutter Web is subject to the browser's
   Same-Origin Policy (CORS) and, separately, browsers never expose the
   `Set-Cookie` response header to JS at all — the original
   `AuthService` assumed it could always read that header.

**Fixed:**
- `AppConfig.baseUrl` now has no fallback; missing config fails
  immediately with an explicit on-screen message (`main.dart`) instead
  of silently hitting a fake domain.
- `ApiClient`/`AuthService` now branch on `kIsWeb`: on web, rely on the
  browser's own cookie jar + `withCredentials: true`; on native
  (Android/iOS — the actual target platforms), keep the manual
  cookie read/attach logic, which works fine since there's no browser
  involved.
- `mobile/README.md` documents the CORS/dev-server setup needed for
  Chrome and recommends developing against an Android emulator/iOS
  simulator instead, since that's the real target and has none of
  this. Also flagged: the GitHub PAT Ahmed shared in chat should be
  revoked/rotated since it's now in chat history.

**Still not done:** same as Session 1 (POS/cart, scanning, shifts;
package fetch/build not verified — no pub.dev access here).

---

## Session 1 — 2026-09-05
**Branch:** `feature/mobile-app-bootstrap`
**Did:**
- Reviewed existing repo: Frappe app `retail` (backend, REST endpoints under `retail/retail/api/`: posapp, inventory, barcode_scan, mobile_scan, shifts, invoice, payment_entry, contact, address, pricing_rule, setting, permission, i18n, m_pesa) + `retail-suite` Vue 3 POS frontend.
- Set up BACKLOG.md / HANDOFF.md / COLLABORATION.md at repo root, mirroring the Frappe Work pattern.
- Bootstrapped a Flutter app under `mobile/`: single codebase for Android + iOS, layered architecture (core/api, core/config, core/storage, features/auth, app/router, app/theme), Riverpod for state, go_router for navigation, dio for HTTP, flutter_secure_storage for token storage.
- Wired a first auth flow: login screen → Frappe `/api/method/login` → session cookie stored securely → authenticated dio client for subsequent calls.

**Not done yet:**
- `flutter pub get` / build not run in this environment (no pub.dev network access here) — needs a real Flutter SDK environment to fetch packages and verify it compiles.
- No screens beyond login yet (POS/cart, barcode scan, shifts are still Planned in BACKLOG.md).
- No decision yet on API key/secret auth vs session-cookie auth for production (session auth assumed for now — flag if API key/secret is preferred for mobile).
- No CI set up for the Flutter app.

**Open questions for Ahmed:**
- Keep `mobile/` inside this repo (monorepo) or split into its own repo? Assumed monorepo for now since it shares the same backend and versioning.
- Auth strategy: session cookie (assumed) vs API key/secret per device?
- Which screen should be built next after auth — POS/cart, barcode scanning, or shifts?
