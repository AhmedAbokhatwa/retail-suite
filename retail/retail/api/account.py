"""Retail Suite account + multi-company access API.

Backs the "Get Started" (new business owner) and company-switching
flows described in Ahmed's spec (2026-09-06): an Account (Frappe User)
is the identity; a Company is a store; one Account can own/access
several Companies. Which Companies a User can see is governed by
Frappe's own User Permission mechanism on the Company doctype — not a
custom table here — because that's what actually restricts every
other doctype with a `company` Link field (Warehouse, POS Profile,
Sales/Purchase Invoice, Retail Setup, ...) automatically. See
setup.py's module docstring for more on why that matters on a shared
site.

SECURITY NOTE for Ahmed specifically: the roles granted in
create_account below were deliberately chosen to NOT include "System
Manager" or "Administrator" — those carry much broader visibility in
ERPNext that can interact with User Permission scoping in ways that
are hard to fully verify without a live site. Before onboarding a
second real customer onto this shared site, explicitly test data
isolation: create two accounts, each with their own Company, and
confirm neither can see the other's Items/Invoices/Warehouses/
Customers/Suppliers/POS Profiles from the mobile app OR the desk UI.
This is the single most important property of a shared-site model and
hasn't been verified against a live instance here.
"""

import frappe
from frappe import _

# Deliberately excludes System Manager / Administrator — see module
# docstring. Covers the feature surface this app actually exposes:
# POS/Sales, Stock/Products, Purchasing.
_NEW_ACCOUNT_ROLES = ("Sales Manager", "Stock Manager", "Purchase Manager")


@frappe.whitelist(allow_guest=True)
def create_account(email: str, password: str, full_name: str = ""):
	"""'Get Started' -> 'Create your account'. Creates a new Frappe User
	only — does NOT create a Company (that's a separate step the app
	calls right after, via setup.create_company, once this account is
	logged in). Password policy is enforced normally (not bypassed) —
	a weak password surfaces as a normal validation error from Frappe.
	"""
	if frappe.db.exists("User", email):
		frappe.throw(_("An account with this email already exists. Try logging in instead."))

	user = frappe.get_doc({
		"doctype": "User",
		"email": email,
		"first_name": full_name or email.split("@")[0],
		"enabled": 1,
		"user_type": "System User",
		"send_welcome_email": 0,
		"new_password": password,
	})
	user.flags.ignore_permissions = True
	user.insert(ignore_permissions=True)

	for role in _NEW_ACCOUNT_ROLES:
		user.add_roles(role)

	return {"status": "success", "email": user.name}


@frappe.whitelist()
def get_my_companies():
	"""Called right after login (and whenever the app needs to show the
	company switcher) — every Company this Account has been granted
	access to, each with whether ITS OWN Setup Wizard is complete.

	Empty list means: this is a brand-new account with no store yet —
	the app should go straight into "Create your first store" (skip
	showing a company picker with nothing to pick).
	"""
	permissions = frappe.get_all(
		"User Permission",
		filters={"user": frappe.session.user, "allow": "Company"},
		fields=["for_value"],
	)

	companies = []
	for p in permissions:
		company = p.for_value
		if not frappe.db.exists("Company", company):
			continue  # stale permission pointing at a deleted Company
		setup_complete = frappe.db.get_value("Retail Setup", company, "setup_complete")
		companies.append({
			"company": company,
			"setup_complete": bool(setup_complete),
		})

	return {"companies": companies}


@frappe.whitelist()
def invite_user_to_company(email: str, company: str):
	"""MVP version of "add an employee to my store": grants an
	EXISTING account access to this Company. Deliberately does not
	create the invited user or send an invitation email — that's a
	real gap (see BACKLOG), not something to fake here. The inviting
	user must already know the employee has created their own account
	first (e.g. told them to sign up, out of band).

	Requires the CALLER to already belong to `company` themselves —
	without this check, any authenticated user could grant themselves
	or anyone else access to any Company on this shared site just by
	knowing its name.
	"""
	caller_belongs = frappe.db.exists(
		"User Permission", {"user": frappe.session.user, "allow": "Company", "for_value": company}
	)
	if not caller_belongs:
		frappe.throw(_("You don't have access to {0}.").format(company), frappe.PermissionError)

	if not frappe.db.exists("User", email):
		frappe.throw(_(
			"No Retail Suite account exists for {0} yet. Ask them to "
			"create an account first, then invite them again."
		).format(email))

	frappe.permissions.add_user_permission("Company", company, email, ignore_permissions=True)
	return {"status": "success"}
