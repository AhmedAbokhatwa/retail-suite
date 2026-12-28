# Demo setup for an auto spare parts trading company (safe to run again)
# bench console:  exec(open('/tmp/demo_setup.py').read())
import frappe

COMPANY = frappe.defaults.get_global_default("company") or frappe.get_all("Company", pluck="name")[0]
CASHIERS = []  # e.g. ["cashier@crowncode.cc"]
VAT_RATE = 0  # 0 keeps the scenario totals; 14 for Egyptian VAT
PROFILE = "كاشير قطع الغيار"
WAREHOUSE = "مخزن قطع الغيار"
ITEM, CARTON = "ALT-COR-01", "Carton"

frappe.db.rollback()  # drop leftovers of a failed run
frappe.clear_cache()
print("site:", frappe.local.site, "| company:", COMPANY)
C = frappe.get_doc("Company", COMPANY)


def leaf(dt, **filters):
	name = frappe.db.get_value(dt, {"is_group": 0, **filters}, "name")
	if name or dt not in ("Item Group", "Supplier Group", "Territory"):
		return name
	key = frappe.scrub(dt)
	parent = frappe.db.get_value(dt, {"is_group": 1}, "name")
	doc = frappe.get_doc({"doctype": dt, f"{key}_name": "قطع غيار", f"parent_{key}": parent}).insert()
	print("created", dt, doc.name)
	return doc.name


def account(default_field, **filters):
	name = C.get(default_field) if default_field else None
	name = name or leaf("Account", company=COMPANY, **filters)
	if not name:
		frappe.throw(f"No account found: {default_field or filters}")
	return name


def get_or_make(dt, filters, **values):
	name = frappe.db.get_value(dt, filters, "name")
	if name:
		return name
	doc = frappe.get_doc({"doctype": dt, **values}).insert()
	print("created", dt, doc.name)
	return doc.name


frappe.db.set_single_value("Stock Settings", "enable_serial_and_batch_no_for_item", 1)

# every lookup uses the visible title, because a site may auto-name records
price_lists = {}
for pl in ("قطاعي", "جملة"):
	price_lists[pl] = get_or_make(
		"Price List",
		{"price_list_name": pl},
		price_list_name=pl,
		currency=C.default_currency,
		selling=1,
		enabled=1,
	)
	frappe.db.set_value("Price List", price_lists[pl], {"selling": 1, "enabled": 1})
frappe.db.commit()
frappe.clear_cache()

# master data
NOS = get_or_make("UOM", {"uom_name": "Nos"}, uom_name="Nos", must_be_whole_number=1)
CARTON = get_or_make("UOM", {"uom_name": CARTON}, uom_name=CARTON, must_be_whole_number=1)
ITEM = get_or_make(
	"Item",
	{"item_code": ITEM},
	item_code=ITEM,
	item_name="دينامو تويوتا كورولا",
	item_group=leaf("Item Group"),
	stock_uom=NOS,
	is_stock_item=1,
	has_serial_no=1,
	uoms=[{"uom": CARTON, "conversion_factor": 6}],
)
for pl, uom, rate in (("قطاعي", NOS, 2000), ("جملة", CARTON, 10800)):
	get_or_make(
		"Item Price",
		{"item_code": ITEM, "price_list": price_lists[pl], "uom": uom},
		item_code=ITEM,
		price_list=price_lists[pl],
		uom=uom,
		price_list_rate=rate,
	)

get_or_make(
	"Supplier",
	{"supplier_name": "شركة التوريدات المتحدة"},
	supplier_name="شركة التوريدات المتحدة",
	supplier_group=leaf("Supplier Group"),
)
root_group = frappe.db.get_value(
	"Customer Group", {"is_group": 1, "parent_customer_group": ["is", "not set"]}, "name"
)
groups, customers = [], {}
for group, customer, pl in (
	("عملاء قطاعي", "عميل نقدي", "قطاعي"),
	("تجار جملة", "مركز النور لقطع الغيار", "جملة"),
):
	g = get_or_make(
		"Customer Group",
		{"customer_group_name": group},
		customer_group_name=group,
		parent_customer_group=root_group,
	)
	customers[customer] = get_or_make(
		"Customer",
		{"customer_name": customer},
		customer_name=customer,
		customer_group=g,
		territory=leaf("Territory"),
		default_price_list=price_lists[pl],
	)
	frappe.db.set_value("Customer", customers[customer], "customer_group", g)
	groups.append(g)

root_wh = frappe.db.get_value(
	"Warehouse", {"company": COMPANY, "is_group": 1, "parent_warehouse": ["is", "not set"]}, "name"
)
warehouse = get_or_make(
	"Warehouse",
	{"warehouse_name": WAREHOUSE, "company": COMPANY},
	warehouse_name=WAREHOUSE,
	company=COMPANY,
	parent_warehouse=root_wh,
)

# accounting
cash = account("default_cash_account", account_type="Cash")
income = account("default_income_account", root_type="Income")
expense = account("default_expense_account", account_type="Cost of Goods Sold")
write_off = account("write_off_account", root_type="Expense")
cost_center = C.cost_center or leaf("Cost Center", company=COMPANY)

mop = get_or_make("Mode of Payment", {"mode_of_payment": "Cash"}, mode_of_payment="Cash", type="Cash")
mop_doc = frappe.get_doc("Mode of Payment", mop)
if not any(r.company == COMPANY for r in mop_doc.accounts):
	mop_doc.append("accounts", {"company": COMPANY, "default_account": cash})
	mop_doc.save()

tax_category = get_or_make("Tax Category", {"title": "قطع غيار"}, title="قطع غيار")
tax_account = account(None, account_type="Tax")
tax_template = get_or_make(
	"Sales Taxes and Charges Template",
	{"title": f"ضريبة قطع الغيار {VAT_RATE}%", "company": COMPANY},
	title=f"ضريبة قطع الغيار {VAT_RATE}%",
	company=COMPANY,
	tax_category=tax_category,
	taxes=[
		{
			"charge_type": "On Net Total",
			"account_head": tax_account,
			"rate": VAT_RATE,
			"description": "VAT",
			"cost_center": cost_center,
		}
	],
)

# POS Profile
values = {
	"company": COMPANY,
	"warehouse": warehouse,
	"currency": C.default_currency,
	"customer": customers["عميل نقدي"],
	"selling_price_list": price_lists["قطاعي"],
	"update_stock": 1,
	"write_off_account": write_off,
	"write_off_cost_center": cost_center,
	"write_off_limit": 1,
	"cost_center": cost_center,
	"income_account": income,
	"expense_account": expense,
	"taxes_and_charges": tax_template,
	"tax_category": tax_category,
}
meta = frappe.get_meta("POS Profile")
if meta.has_field("project"):
	values["project"] = get_or_make(
		"Project", {"project_name": "Demo Retail"}, project_name="Demo Retail", company=COMPANY
	)

exists = frappe.db.exists("POS Profile", PROFILE)
profile = frappe.get_doc("POS Profile", PROFILE) if exists else frappe.new_doc("POS Profile")
profile.update(values)
profile.set("payments", [{"mode_of_payment": mop, "default": 1}])
profile.set("customer_groups", [{"customer_group": g} for g in groups])
if CASHIERS:
	profile.set("applicable_for_users", [{"user": u} for u in CASHIERS])
if exists:
	profile.save()
else:
	profile.insert(set_name=PROFILE)

# ── Extra test items: plain, barcode, batch, serial + batch ──────────────────
PROJECT = values.get("project")
BARCODE = "6220000000013"  # valid EAN-13


def test_item(code, title, rate, **flags):
	item = get_or_make(
		"Item",
		{"item_code": code},
		item_code=code,
		item_name=title,
		item_group=leaf("Item Group"),
		stock_uom=NOS,
		is_stock_item=1,
		**flags,
	)
	for pl in price_lists.values():
		get_or_make(
			"Item Price",
			{"item_code": item, "price_list": pl, "uom": NOS},
			item_code=item,
			price_list=pl,
			uom=NOS,
			price_list_rate=rate,
		)
	return item


def batch(item, batch_id):
	return get_or_make("Batch", {"batch_id": batch_id, "item": item}, batch_id=batch_id, item=item)


def receive(marker, item, rows):
	"""Material Receipt, one time only: `marker` in the remarks stops a second entry."""
	if frappe.db.exists("Stock Entry", {"docstatus": 1, "remarks": marker}):
		return
	common = {
		"item_code": item,
		"t_warehouse": warehouse,
		"uom": NOS,
		"stock_uom": NOS,
		"conversion_factor": 1,
		"cost_center": cost_center,
		"project": PROJECT,
	}
	doc = frappe.get_doc(
		{
			"doctype": "Stock Entry",
			"company": COMPANY,
			"stock_entry_type": frappe.db.get_value("Stock Entry Type", {"purpose": "Material Receipt"}),
			"purpose": "Material Receipt",
			"project": PROJECT,
			"remarks": marker,
			"items": [{**common, **row} for row in rows],
		}
	)
	doc.insert()
	doc.submit()
	print("received", item, doc.name)


def serial_list(start, end):
	return "\n".join(f"DEMO-SB-{i:04d}" for i in range(start, end + 1))


plain = test_item("DEMO-PLAIN", "فلتر هواء - تجربة بدون تتبع", 150)
receive("DEMO-SEED-PLAIN", plain, [{"qty": 20, "basic_rate": 100}])

barcoded = test_item("DEMO-BARCODE", "بوجيه - تجربة باركود", 120)
owner = frappe.db.get_value("Item Barcode", {"barcode": BARCODE}, "parent")
if owner and owner != barcoded:
	frappe.throw(f"Barcode {BARCODE} is already used by {owner}")
if not owner:
	doc = frappe.get_doc("Item", barcoded)
	doc.append("barcodes", {"barcode": BARCODE})
	doc.save()
receive("DEMO-SEED-BARCODE", barcoded, [{"qty": 30, "basic_rate": 80}])

# two batches, so the POS has to ask which one
oil = test_item("DEMO-BATCH", "زيت محرك - تجربة باتش", 400, has_batch_no=1)
receive(
	"DEMO-SEED-BATCH",
	oil,
	[
		{"qty": 10, "basic_rate": 300, "use_serial_batch_fields": 1, "batch_no": batch(oil, "DEMO-OIL-B01")},
		{"qty": 8, "basic_rate": 300, "use_serial_batch_fields": 1, "batch_no": batch(oil, "DEMO-OIL-B02")},
	],
)

pump = test_item("DEMO-SB", "طلمبة بنزين - تجربة سيريال وباتش", 1800, has_serial_no=1, has_batch_no=1)
receive(
	"DEMO-SEED-SB",
	pump,
	[
		{
			"qty": 3,
			"basic_rate": 1300,
			"use_serial_batch_fields": 1,
			"batch_no": batch(pump, f"DEMO-PUMP-B0{n}"),
			"serial_no": serial_list(start, start + 2),
		}
		for n, start in ((1, 1), (2, 4))
	],
)

frappe.db.commit()
frappe.clear_cache()
print("\nDONE | company:", COMPANY, "| warehouse:", warehouse, "| POS Profile:", profile.name)

print("\nTest items (stock in", warehouse + "):")
for code in ("ALT-COR-01", plain, barcoded, oil, pump):
	print("-", code, "|", frappe.db.get_value("Item", code, "item_name"))
	print("    barcodes:", frappe.get_all("Item Barcode", {"parent": code}, pluck="barcode"))
	print("    batches: ", frappe.get_all("Batch", {"item": code}, pluck="name"))
	serial_nos = frappe.get_all(
		"Serial No",
		{"item_code": code, "warehouse": warehouse, "status": "Active"},
		pluck="name",
		order_by="name",
	)
	if serial_nos:
		print(f"    serials:  {len(serial_nos)} available, from {serial_nos[0]} to {serial_nos[-1]}")
