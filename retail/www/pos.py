import frappe

no_cache = 1


def get_context(context):
	if frappe.session.user == "Guest":
		frappe.local.flags.redirect_location = "/login?redirect-to=/pos"
		raise frappe.Redirect
	html = frappe.read_file("assets/retail/retail_suite/index.html")

	csrf_token = frappe.sessions.get_csrf_token() if frappe.session.user != "Guest" else ""
	boot_script = f"<script>window.csrf_token = {frappe.as_json(csrf_token)};</script>"

	if "<head>" in html:
		html = html.replace("<head>", "<head>" + boot_script, 1)
	else:
		html = boot_script + html

	context.index_html = html
