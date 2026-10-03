"""Retail Suite Setup Wizard API — one Company's onboarding at a time.

Backs the mobile app's onboarding flow (Company -> Warehouse -> POS
Profile -> Payment Methods -> Dashboard). Persists progress in a
"Retail Setup" row per Company (retail/retail/doctype/retail_setup/,
autoname: field:company) so the backend is the source of truth, not
the app's local storage — a reinstall or a different device sees the
same state via `get_setup_status(company)`.

This site is SHARED across all Retail Suite customers (Ahmed's
direction, 2026-09-06) — many unrelated businesses' Companies live on
one Frappe instance. A Frappe User (= one "Account") can own/access
several Companies; which ones is governed by Frappe's own User
Permission mechanism on the Company doctype (see account.py's
`get_my_companies`), not a custom table — every doctype with a
`company` Link field (Warehouse, POS Profile, Sales Invoice, Purchase
Invoice, Retail Setup itself, ...) is automatically scoped by that
same User Permission, which is exactly the isolation a shared site
needs between customers.

Every create_* function is idempotent: safe to call again after a
crash/retry without creating duplicate Companies/Warehouses/POS
Profiles/Mode of Payments. Each checks that Company's Retail Setup row
first, then falls back to checking for an existing record by name/
filters before creating anything new.
"""

import json

import frappe
from frappe import _


def _setup_doc(company: str):
	"""Fetch-or-new the Retail Setup row for this specific Company —
	NOT a singleton anymore (see this module's docstring for why).
	"""
	if frappe.db.exists("Retail Setup", company):
		return frappe.get_doc("Retail Setup", company)
	doc = frappe.new_doc("Retail Setup")
	doc.company = company
	return doc


def _to_status(setup) -> dict:
	return {
		"setup_complete": bool(setup.setup_complete),
		"company": setup.company,
		"warehouse": setup.warehouse,
		"pos_profile": setup.pos_profile,
		"default_customer": setup.default_customer,
		"price_list": setup.price_list,
		"payment_methods": json.loads(setup.payment_methods) if setup.payment_methods else [],
	}


@frappe.whitelist()
def get_setup_status(company: str):
	"""The app calls this for a specific Company — after login it
	fetches the account's companies (account.get_my_companies) and, for
	whichever one is the current context, checks this to decide: show
	the Setup Wizard (resuming wherever it left off), or go straight to
	the Dashboard for that Company.
	"""
	return _to_status(_setup_doc(company))


@frappe.whitelist()
def get_retail_setup(company: str):
	"""Same data as get_setup_status — kept as a separate name because
	the mobile app also calls this later (e.g. Open Shift) once setup
	is already complete, where "status" reads oddly. Both just proxy
	the same per-Company row.
	"""
	return get_setup_status(company)


def _unique_abbr(company_name: str) -> str:
	"""Company.abbr must be unique. Derive one from initials, then
	disambiguate with a trailing digit if it collides."""
	words = [w for w in company_name.upper().split() if w]
	base = "".join(w[0] for w in words)[:5] or "CO"
	abbr = base
	i = 1
	while frappe.db.exists("Company", {"abbr": abbr}):
		i += 1
		abbr = f"{base}{i}"
	return abbr


@frappe.whitelist()
def create_company(store_name: str, company_name: str, country: str, currency: str):
	"""Step 1 of the wizard — creates a NEW Company for the current
	account (a user can run this multiple times, once per store they
	own; see account.py's "Add Store" flow). Grants the creating user a
	User Permission on the new Company immediately, so they can see/use
	it without a separate invite step for their own store.

	Idempotent within a single attempt: if a Company with this exact
	name already exists AND the current user already has permission on
	it, reuses it rather than erroring (covers "retry after the insert
	succeeded but the response was lost").
	"""
	existing = frappe.db.exists("Company", {"company_name": company_name})
	if existing and frappe.db.exists("User Permission", {"user": frappe.session.user, "allow": "Company", "for_value": existing}):
		return {"status": "success", "company": existing, "reused": True}

	if existing:
		company_name_resolved = existing
	else:
		company = frappe.get_doc({
			"doctype": "Company",
			"company_name": company_name,
			"abbr": _unique_abbr(company_name),
			"default_currency": currency,
			"country": country,
			# Without this, Company.cost_center / write_off_account never
			# get populated — and POS Profile requires both. Confirmed by
			# reading erpnext's company.json/pos_profile.json directly
			# (this repo has no local ERPNext source to check against).
			"create_chart_of_accounts_based_on": "Standard Template",
			"chart_of_accounts": "Standard",
		})
		company.insert(ignore_permissions=True)
		company_name_resolved = company.name

	frappe.permissions.add_user_permission("Company", company_name_resolved, frappe.session.user)

	setup = _setup_doc(company_name_resolved)
	setup.company = company_name_resolved
	setup.save(ignore_permissions=True)

	return {"status": "success", "company": company_name_resolved, "reused": bool(existing)}


@frappe.whitelist()
def create_warehouse(warehouse_name: str, company: str):
	"""Step 2. Idempotent: reuses an existing Warehouse with the same
	warehouse_name + company (Frappe appends " - <company abbr>" to the
	actual doc name, so we match on the warehouse_name field, not the
	full autoname).
	"""
	setup = _setup_doc(company)
	if setup.warehouse and frappe.db.exists("Warehouse", setup.warehouse):
		return {"status": "success", "warehouse": setup.warehouse, "reused": True}

	existing = frappe.db.exists("Warehouse", {"warehouse_name": warehouse_name, "company": company})
	if existing:
		warehouse_name_resolved = existing
	else:
		warehouse = frappe.get_doc({
			"doctype": "Warehouse",
			"warehouse_name": warehouse_name,
			"company": company,
		})
		warehouse.insert(ignore_permissions=True)
		warehouse_name_resolved = warehouse.name

	setup.warehouse = warehouse_name_resolved
	setup.save(ignore_permissions=True)

	return {"status": "success", "warehouse": warehouse_name_resolved, "reused": bool(existing)}


def _ensure_leaf_customer_group() -> str:
	"""'All Customer Groups' is the tree root (`is_group=1`) — ERPNext's
	own `Customer.validate_customer_group()` explicitly rejects
	assigning a group-type node to a real Customer ("Cannot select a
	Group type Customer Group"), confirmed by reading `customer.py`
	directly. Reuse the "Individual" leaf group most ERPNext sites
	already have from default records; create it under the tree root
	otherwise. Not company-scoped — Customer Group is a shared
	site-wide tree in ERPNext, same as Territory; nothing about it
	identifies a Company.
	"""
	if frappe.db.exists("Customer Group", "Individual"):
		is_group = frappe.db.get_value("Customer Group", "Individual", "is_group")
		if not is_group:
			return "Individual"

	root = frappe.db.get_value("Customer Group", {"is_group": 1, "parent_customer_group": ["in", ["", None]]}, "name")
	root = root or "All Customer Groups"

	group = frappe.get_doc({
		"doctype": "Customer Group",
		"customer_group_name": "Individual",
		"parent_customer_group": root,
		"is_group": 0,
	})
	group.insert(ignore_permissions=True)
	return group.name


def _ensure_default_customer(company: str) -> str:
	"""The default walk-in customer for this Company's POS sales.
	Scoped per company (not a single record shared site-wide, and not
	tied to the app user who ran the wizard) — ERPNext's Customer
	doctype has no native "belongs to this Company only" field, so
	each Company on this shared site needs its own distinctly-named
	record rather than colliding with another Company's.
	"""
	abbr = frappe.db.get_value("Company", company, "abbr")
	name = f"Walk-in Customer - {abbr}"

	if frappe.db.exists("Customer", name):
		return name

	customer = frappe.get_doc({
		"doctype": "Customer",
		"customer_name": name,
		"customer_type": "Individual",
		"customer_group": _ensure_leaf_customer_group(),
		"territory": frappe.db.get_single_value("Selling Settings", "territory") or "All Territories",
	})
	customer.insert(ignore_permissions=True)
	return customer.name


def _default_price_list(currency: str) -> str:
	"""'Standard Selling' is created by ERPNext's own default fixtures
	on many fresh sites and is shared/site-wide (Price List has no
	Company field at all in ERPNext) — reuse it across Companies, but
	only if its currency actually matches this Company's (Price
	List.currency is required, and a mismatch would force currency
	conversion onto every POS sale via this profile). Otherwise create
	a currency-specific one instead of silently forcing the mismatch —
	which then gets reused by any other Company on this site with that
	same currency.
	"""
	existing_currency = frappe.db.get_value("Price List", "Standard Selling", "currency")
	if existing_currency and existing_currency == currency:
		return "Standard Selling"

	name = "Standard Selling" if not existing_currency else f"Standard Selling - {currency}"
	if frappe.db.exists("Price List", name):
		return name

	price_list = frappe.get_doc({
		"doctype": "Price List",
		"price_list_name": name,
		"selling": 1,
		"currency": currency,
	})
	price_list.insert(ignore_permissions=True)
	return price_list.name


@frappe.whitelist()
def create_pos_profile(pos_name: str, company: str, warehouse: str):
	"""Step 3. Idempotent: reuses this Company's existing POS Profile,
	or an existing one with the same name, on retry.

	This is the record that removes the hard-coded 'Default' POS
	Profile dependency the mobile app used to have — every screen that
	calls `posapp.get_items` / creates invoices now reads whichever
	`pos_profile` belongs to the CURRENT Company context instead
	(see `pos_config.dart` / account.py's `get_my_companies` on the
	Flutter side for how "current company" is tracked).
	"""
	setup = _setup_doc(company)
	if setup.pos_profile and frappe.db.exists("POS Profile", setup.pos_profile):
		return {"status": "success", "pos_profile": setup.pos_profile, "reused": True}

	default_customer = _ensure_default_customer(company)
	company_doc = frappe.get_doc("Company", company)
	price_list = _default_price_list(company_doc.default_currency)

	# POS Profile requires both of these (`reqd: 1` on pos_profile.json) —
	# they only exist because create_company set up a Chart of Accounts.
	# Company has no separate "write-off cost center" field, so the
	# company's main cost center doubles as both.
	write_off_account = company_doc.write_off_account
	write_off_cost_center = company_doc.cost_center
	if not write_off_account or not write_off_cost_center:
		frappe.throw(_(
			"Company '{0}' has no default accounts set up yet (write-off "
			"account / cost center). This usually means its Chart of "
			"Accounts wasn't created — check the Company record."
		).format(company))

	# POS Profile names are global (autoname: Prompt) — two different
	# Companies on this shared site could both want a "Main POS". Scope
	# it so they don't collide.
	scoped_pos_name = pos_name if not frappe.db.exists("POS Profile", pos_name) else f"{pos_name} - {company_doc.abbr}"

	existing = frappe.db.exists("POS Profile", scoped_pos_name)
	if existing:
		pos_profile_name = existing
	else:
		profile = frappe.get_doc({
			"doctype": "POS Profile",
			"name": scoped_pos_name,
			"company": company,
			"warehouse": warehouse,
			"currency": company_doc.default_currency,
			"selling_price_list": price_list,
			"customer": default_customer,
			"write_off_account": write_off_account,
			"write_off_cost_center": write_off_cost_center,
			"write_off_limit": 5,
		})
		profile.insert(ignore_permissions=True)
		pos_profile_name = profile.name

	setup.pos_profile = pos_profile_name
	setup.default_customer = default_customer
	setup.price_list = price_list
	setup.save(ignore_permissions=True)

	return {
		"status": "success",
		"pos_profile": pos_profile_name,
		"default_customer": default_customer,
		"price_list": price_list,
		"reused": bool(existing),
	}


def _ensure_mode_of_payment(name: str) -> str:
	if frappe.db.exists("Mode of Payment", name):
		return name
	# Mode of Payment is shared/site-wide (no Company field) — reused
	# across every Company on this site that picks "Cash"/"Card", same
	# as the Price List and Customer Group helpers above. Deliberately
	# minimal: no default account mapping per company here. That's
	# needed for Payment Entry / full accounting reconciliation later,
	# but isn't required to save/submit a Sales Invoice with this
	# payment method for the MVP. Flagged in BACKLOG as a follow-up.
	mop = frappe.get_doc({
		"doctype": "Mode of Payment",
		"mode_of_payment": name,
		"type": "Cash" if name == "Cash" else "Bank",
	})
	mop.insert(ignore_permissions=True)
	return mop.name


@frappe.whitelist()
def configure_payment_methods(pos_profile: str, methods, company: str):
	"""Step 4. `methods` is a JSON list of Mode of Payment names, e.g.
	["Cash", "Card"]. Idempotent: reuses existing Mode of Payment
	records, and only adds rows to the POS Profile's payments table for
	methods not already there — doesn't clear/duplicate on retry.
	"""
	methods = frappe.parse_json(methods)
	profile = frappe.get_doc("POS Profile", pos_profile)

	existing_methods = {row.mode_of_payment for row in profile.payments}

	for i, method_name in enumerate(methods):
		mop_name = _ensure_mode_of_payment(method_name)
		if mop_name in existing_methods:
			continue
		profile.append("payments", {
			"mode_of_payment": mop_name,
			"default": 1 if i == 0 and not existing_methods else 0,
		})

	profile.save(ignore_permissions=True)

	setup = _setup_doc(company)
	setup.payment_methods = json.dumps(sorted(existing_methods | set(methods)))
	setup.save(ignore_permissions=True)

	return {"status": "success", "payment_methods": json.loads(setup.payment_methods)}


@frappe.whitelist()
def complete_setup(company: str):
	"""Step 5 — marks this Company's wizard done. The app should have
	already called create_company/create_warehouse/create_pos_profile/
	configure_payment_methods successfully before this; it's a
	deliberate separate step so a crash between those and "done" still
	resumes into the wizard (setup_complete stays 0) rather than
	silently treating a half-finished setup as complete.
	"""
	setup = _setup_doc(company)
	if not (setup.company and setup.warehouse and setup.pos_profile):
		frappe.throw(_("Complete Company, Warehouse, and POS Profile setup first."))

	setup.setup_complete = 1
	setup.setup_completed_on = frappe.utils.now()
	setup.save(ignore_permissions=True)

	return {"status": "success"}
