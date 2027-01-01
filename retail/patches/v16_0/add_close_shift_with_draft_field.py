from frappe.custom.doctype.custom_field.custom_field import create_custom_fields


def execute():
	"""Closing a shift reads this POS Profile field, which the app never defined."""
	create_custom_fields(
		{
			"POS Profile": [
				{
					"fieldname": "custom_allow_close_shift_with_draft_invoice",
					"label": "Allow Close Shift With Draft Invoice",
					"fieldtype": "Check",
					"insert_after": "posa_allow_delete",
					"default": "0",
				}
			]
		},
		update=False,
	)
