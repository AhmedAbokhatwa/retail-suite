# Copyright (c) 2026, Crown Code and contributors
# For license information, please see license.txt

import frappe
from frappe.model.document import Document


class RetailSetup(Document):
	"""One record per Company (autoname: field:company) holding that
	Company's POS configuration (Warehouse/POS Profile/Payment
	Methods), created by the mobile app's Setup Wizard. A single
	Frappe User can own/access multiple Companies, each with its own
	Retail Setup row — see retail/retail/api/setup.py and
	retail/retail/api/account.py for the whitelisted API that reads
	and writes this doc; the wizard never touches it directly.

	This used to be a site-wide singleton (one record total), before
	the shared-site multi-company model was adopted — see HANDOFF.md
	for that history if something looks like it's assuming "only one
	company ever" and it shouldn't.
	"""

	pass
