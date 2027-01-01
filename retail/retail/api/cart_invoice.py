# Load an existing Sales Invoice into the POS cart, and return part of it.
import frappe
from frappe import _
from frappe.utils import cint, flt

from erpnext.accounts.doctype.sales_invoice.sales_invoice import make_sales_return
from retail.retail.api.serial import split_serials


def row_tracking(row):
	"""Serial and batch numbers of an invoice row, from its fields or its bundle."""
	serials = split_serials(row.serial_no)
	batch_no = row.batch_no
	if row.serial_and_batch_bundle and (not serials or not batch_no):
		entries = frappe.get_all(
			"Serial and Batch Entry",
			filters={"parent": row.serial_and_batch_bundle},
			fields=["serial_no", "batch_no"],
			order_by="idx",
		)
		serials = serials or [e.serial_no for e in entries if e.serial_no]
		batch_no = batch_no or next((e.batch_no for e in entries if e.batch_no), None)
	return serials, batch_no


def returned_by_row(invoice_name):
	"""What was already returned, per original invoice row."""
	returned = {}
	returns = frappe.get_all(
		"Sales Invoice", filters={"return_against": invoice_name, "docstatus": 1, "is_return": 1}, pluck="name"
	)
	for name in returns:
		for row in frappe.get_doc("Sales Invoice", name).items:
			done = returned.setdefault(row.sales_invoice_item, {"qty": 0, "serials": set()})
			done["qty"] += abs(flt(row.qty))
			done["serials"].update(row_tracking(row)[0])
	return returned


@frappe.whitelist()
def get_invoice_for_cart(invoice_name, for_return=0):
	doc = frappe.get_doc("Sales Invoice", invoice_name)
	doc.check_permission("read")
	return cart_data(doc, cint(for_return))


def cart_data(doc, for_return=False):
	returned = returned_by_row(doc.name) if for_return else {}

	items = []
	for row in doc.items:
		serials, batch_no = row_tracking(row)
		done = returned.get(row.name, {"qty": 0, "serials": set()})
		qty = flt(row.qty) - done["qty"]
		if qty <= 0:
			continue
		serials = [s for s in serials if s not in done["serials"]]
		item = frappe.get_cached_value(
			"Item", row.item_code, ["image", "item_group", "has_serial_no", "has_batch_no"], as_dict=True
		)
		items.append(
			{
				"row": row.name,
				"item_code": row.item_code,
				"item_name": row.item_name,
				"image": item.image,
				"item_group": item.item_group,
				"barcode": row.barcode,
				"qty": qty,
				"uom": row.uom,
				"stock_uom": row.stock_uom,
				"conversion_factor": row.conversion_factor,
				"rate": row.rate,
				"price_list_rate": row.price_list_rate,
				"has_serial_no": item.has_serial_no,
				"has_batch_no": item.has_batch_no,
				"serial_no": "\n".join(serials),
				"batch_no": batch_no,
				"actual_qty": frappe.db.get_value(
					"Bin", {"item_code": row.item_code, "warehouse": row.warehouse}, "actual_qty"
				),
			}
		)

	return {
		"name": doc.name,
		"customer": doc.customer,
		"posting_date": doc.posting_date,
		"grand_total": doc.grand_total,
		"net_total": doc.net_total,
		"total_taxes_and_charges": doc.total_taxes_and_charges,
		"discount_amount": doc.discount_amount,
		"additional_discount_percentage": doc.additional_discount_percentage,
		"apply_discount_on": doc.apply_discount_on,
		"items": items,
		"payments": [{"mode_of_payment": p.mode_of_payment, "amount": p.amount} for p in doc.payments],
		"taxes": [
			{
				"charge_type": t.charge_type,
				"account_head": t.account_head,
				"description": t.description,
				"rate": t.rate,
				"tax_amount": t.tax_amount,
				"included_in_print_rate": t.included_in_print_rate,
			}
			for t in doc.taxes
		],
	}


def profile_tax_template(pos):
	"""The POS Profile template, else the company default, as ERPNext applies on save."""
	return pos.taxes_and_charges or frappe.db.get_value(
		"Sales Taxes and Charges Template", {"is_default": 1, "company": pos.company, "disabled": 0}
	)


@frappe.whitelist()
def get_tax_accounts(pos_profile):
	"""Tax / Chargeable accounts, plus every account a sales tax template uses."""
	frappe.has_permission("POS Profile", "read", doc=pos_profile, throw=True)
	company = frappe.db.get_value("POS Profile", pos_profile, "company")

	template_rates = {}
	templates = frappe.get_all(
		"Sales Taxes and Charges Template", filters={"company": company, "disabled": 0}, pluck="name"
	)
	for row in frappe.get_all(
		"Sales Taxes and Charges",
		filters={"parenttype": "Sales Taxes and Charges Template", "parent": ["in", templates or [""]]},
		fields=["account_head", "rate"],
	):
		# keep the first non zero rate of an account
		template_rates[row.account_head] = template_rates.get(row.account_head) or row.rate

	accounts = frappe.get_all(
		"Account",
		filters={"company": company, "is_group": 0, "disabled": 0},
		or_filters=[
			["account_type", "in", ["Tax", "Chargeable"]],
			["name", "in", list(template_rates) or [""]],
		],
		fields=["name", "account_name", "tax_rate"],
		order_by="account_name",
	)
	for account in accounts:
		account.tax_rate = template_rates.get(account.name) or account.tax_rate
	return accounts


def apply_cart_taxes(invoice_doc, taxes, pos):
	"""Use the tax rows the cashier edited instead of the profile template."""
	allowed = {a.name for a in get_tax_accounts(pos.name)}
	allowed.update(t.account_head for t in invoice_doc.taxes)
	template_name = profile_tax_template(pos)
	if template_name:
		template = frappe.get_cached_doc("Sales Taxes and Charges Template", template_name)
		allowed.update(t.account_head for t in template.taxes)

	rows = []
	for tax in taxes:
		if tax.get("account_head") not in allowed:
			frappe.throw(_("{0} is not a tax account").format(tax.get("account_head")))
		rows.append(
			{
				"charge_type": tax.get("charge_type") or "On Net Total",
				"account_head": tax["account_head"],
				"description": tax.get("description") or tax["account_head"],
				"rate": flt(tax.get("rate")),
				"tax_amount": flt(tax.get("amount")) if tax.get("charge_type") == "Actual" else 0,
				"included_in_print_rate": cint(tax.get("included_in_print_rate")),
				"cost_center": pos.cost_center,
			}
		)
	invoice_doc.set("taxes", rows)
	invoice_doc.taxes_and_charges = None


def make_partial_return(invoice_name, lines):
	"""A return document for the cart lines only: [{row, qty, serial_no}]."""
	source = frappe.get_doc("Sales Invoice", invoice_name)
	source.check_permission("read")
	wanted = {}
	for line in lines:
		wanted[line["row"]] = line
	returned = returned_by_row(invoice_name)

	return_doc = make_sales_return(invoice_name)
	rows, partial = [], bool(returned)
	for row in return_doc.items:
		line = wanted.pop(row.sales_invoice_item, None)
		if not line:
			partial = True
			continue
		original = next(r for r in source.items if r.name == row.sales_invoice_item)
		done = returned.get(original.name, {"qty": 0, "serials": set()})
		qty = abs(flt(line.get("qty")))
		if not qty or qty > flt(original.qty) - done["qty"]:
			frappe.throw(_("Row {0}: cannot return {1} of {2}").format(original.idx, qty, original.item_name))
		partial = partial or qty != flt(original.qty)

		serials, batch_no = row_tracking(original)
		if serials:
			chosen = split_serials(line.get("serial_no"))
			valid = set(serials) - done["serials"]
			if len(chosen) != cint(round(qty * flt(original.conversion_factor or 1))) or not set(chosen) <= valid:
				frappe.throw(_("Row {0}: check the serial numbers to return").format(original.idx))
			row.serial_no = "\n".join(chosen)
		if serials or batch_no:
			row.batch_no = batch_no
			row.use_serial_batch_fields = 1
			row.serial_and_batch_bundle = None
		row.qty = -qty
		row.stock_qty = -qty * flt(row.conversion_factor or 1)
		rows.append(row)

	if wanted or not rows:
		frappe.throw(_("The return does not match the original invoice"))
	return_doc.set("items", rows)

	if partial:
		ratio = sum(abs(r.qty * r.rate) for r in rows) / (sum(r.qty * r.rate for r in source.items) or 1)
		if source.discount_amount and not source.additional_discount_percentage:
			return_doc.discount_amount = -abs(flt(source.discount_amount) * ratio)
		return_doc.calculate_taxes_and_totals()
		# refund no more than was actually paid on the original
		total = abs(flt(return_doc.rounded_total or return_doc.grand_total))
		refund = min(total, flt(source.paid_amount) - flt(source.change_amount))
		for index, payment in enumerate(return_doc.payments):
			payment.amount = -refund if index == 0 else 0
			payment.base_amount = payment.amount * flt(return_doc.conversion_rate or 1)
		return_doc.paid_amount = -refund

	return return_doc
