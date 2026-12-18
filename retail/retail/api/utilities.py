import frappe
from frappe import _


@frappe.whitelist()
def get_csrf_token():
	"""Return the CSRF token of the current logged-in session."""
	if frappe.session.user == "Guest":
		frappe.throw(_("Authentication required"), frappe.AuthenticationError)

	return {"csrf_token": frappe.sessions.get_csrf_token()}
