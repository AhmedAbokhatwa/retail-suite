# Copyright (c) 2026, Crown Code and contributors
# For license information, please see license.txt

import frappe
from frappe.model.document import Document


class RetailSetup(Document):
	"""Singleton holding Retail Suite's site-wide POS configuration
	(Company/Warehouse/POS Profile/Payment Methods) created by the
	mobile app's first-run Setup Wizard. See
	retail/retail/api/setup.py for the whitelisted API that reads and
	writes this doc — the wizard never touches it directly.
	"""

	pass
