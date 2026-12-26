# Run demo_setup first.
# Retail demo cycle: opening -> purchase -> retail sale -> wholesale sale
# In bench console:  exec(open('/tmp/demo_cycle.py').read())
import frappe
from frappe.utils import nowdate

ITEM, CARTON, PER_CARTON = "ALT-COR-01", "Carton", 6
SUPPLIER = "شركة التوريدات المتحدة"
CASH_CUSTOMER, WS_CUSTOMER = "عميل نقدي", "مركز النور لقطع الغيار"
RETAIL_PL, WS_PL = "قطاعي", "جملة"

COMPANY = frappe.defaults.get_global_default("company") or frappe.get_all("Company", pluck="name")[0]
C = frappe.get_doc("Company", COMPANY)


def first(dt, filters=None):
	name = frappe.db.get_value(dt, filters or {}, "name")
	if not name:
		frappe.throw(f"No {dt} found for {filters}")
	return name


WH = frappe.db.get_value(
	"Warehouse", {"company": COMPANY, "is_group": 0, "warehouse_name": "مخزن قطع الغيار"}
) or first("Warehouse", {"company": COMPANY, "is_group": 0})

# real record names (a site may auto-name records)
ITEM = frappe.db.get_value("Item", {"item_code": ITEM}) or ITEM
CARTON = frappe.db.get_value("UOM", {"uom_name": CARTON}) or CARTON
NOS = frappe.db.get_value("UOM", {"uom_name": "Nos"}) or "Nos"
RETAIL_PL = frappe.db.get_value("Price List", {"price_list_name": RETAIL_PL}) or RETAIL_PL
WS_PL = frappe.db.get_value("Price List", {"price_list_name": WS_PL}) or WS_PL


def serials(a, b):
	return "\n".join(f"ALT-{i:05d}" for i in range(a, b + 1))


def done(doc):
	project = frappe.db.get_value("Project", {"project_name": "Demo Retail"})
	if project:
		for d in [doc, *doc.get_all_children()]:
			if d.meta.has_field("project"):
				d.project = project
	doc.insert()
	doc.submit()
	print(f"OK  {doc.doctype}: {doc.name}")
	return doc


def opening():
	if frappe.db.exists("Serial No", "ALT-00001"):
		return print("opening already done")
	done(
		frappe.get_doc(
			{
				"doctype": "Stock Reconciliation",
				"company": COMPANY,
				"purpose": "Opening Stock",
				"expense_account": first(
					"Account", {"company": COMPANY, "account_type": "Temporary", "is_group": 0}
				),
				"cost_center": C.cost_center,
				"items": [
					{
						"item_code": ITEM,
						"warehouse": WH,
						"qty": 12,
						"valuation_rate": 1500,
						"use_serial_batch_fields": 1,
						"serial_no": serials(1, 12),
					}
				],
			}
		)
	)
	frappe.db.commit()


def purchase():
	if frappe.db.exists("Serial No", "ALT-00013"):
		return print("purchase already done")
	from erpnext.accounts.doctype.payment_entry.payment_entry import get_payment_entry
	from erpnext.buying.doctype.purchase_order.purchase_order import make_purchase_receipt
	from erpnext.stock.doctype.purchase_receipt.purchase_receipt import make_purchase_invoice

	supplier = first("Supplier", {"supplier_name": SUPPLIER})
	po = done(
		frappe.get_doc(
			{
				"doctype": "Purchase Order",
				"company": COMPANY,
				"supplier": supplier,
				"schedule_date": nowdate(),
				"ignore_pricing_rule": 1,
				"items": [
					{
						"item_code": ITEM,
						"qty": 5,
						"uom": CARTON,
						"conversion_factor": PER_CARTON,
						"rate": 9000,
						"warehouse": WH,
						"schedule_date": nowdate(),
					}
				],
			}
		)
	)
	pr = make_purchase_receipt(po.name)
	pr.items[0].use_serial_batch_fields = 1
	pr.items[0].serial_no = serials(13, 42)
	done(pr)
	pi = done(make_purchase_invoice(pr.name))
	pe = get_payment_entry(
		"Purchase Invoice", pi.name, party_amount=20000, bank_account=C.default_cash_account
	)
	pe.reference_no, pe.reference_date = "DEMO", nowdate()
	done(pe)
	frappe.db.commit()


def sell(customer_name, price_list, qty, uom, factor, rate, sn, paid):
	if frappe.db.get_value("Serial No", sn.split("\n")[0], "status") == "Delivered":
		return print("this sale is already done")
	from erpnext.accounts.doctype.payment_entry.payment_entry import get_payment_entry

	si = done(
		frappe.get_doc(
			{
				"doctype": "Sales Invoice",
				"company": COMPANY,
				"customer": first("Customer", {"customer_name": customer_name}),
				"selling_price_list": price_list,
				"update_stock": 1,
				"ignore_pricing_rule": 1,
				"items": [
					{
						"item_code": ITEM,
						"qty": qty,
						"uom": uom,
						"conversion_factor": factor,
						"rate": rate,
						"warehouse": WH,
						"use_serial_batch_fields": 1,
						"serial_no": sn,
					}
				],
			}
		)
	)
	pe = get_payment_entry("Sales Invoice", si.name, party_amount=paid, bank_account=C.default_cash_account)
	pe.reference_no, pe.reference_date = "DEMO", nowdate()
	done(pe)
	frappe.db.commit()


def retail_sale():
	sell(CASH_CUSTOMER, RETAIL_PL, 1, NOS, 1, 2000, serials(1, 1), None)


def wholesale_sale():
	sell(WS_CUSTOMER, WS_PL, 2, CARTON, PER_CARTON, 10800, serials(13, 24), 10000)


def report():
	qty, value = frappe.db.sql(
		"""select ifnull(sum(actual_qty),0), ifnull(sum(stock_value_difference),0)
        from `tabStock Ledger Entry` where item_code=%s and warehouse=%s and is_cancelled=0""",
		(ITEM, WH),
	)[0]
	print(f"qty = {qty} | value = {value}")
	for s in ("ALT-00001", "ALT-00013", "ALT-00025"):
		print(s, frappe.db.get_value("Serial No", s, ["status", "warehouse"]))
