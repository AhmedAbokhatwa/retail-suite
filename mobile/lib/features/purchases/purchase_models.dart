class Supplier {
  const Supplier({required this.name, this.supplierGroup, this.mobileNo});
  final String name; // Frappe doctype name == the supplier's display name here
  final String? supplierGroup;
  final String? mobileNo;
}

class PurchaseInvoiceSummary {
  const PurchaseInvoiceSummary({
    required this.name,
    required this.supplier,
    required this.grandTotal,
    required this.postingDate,
    required this.status,
  });

  final String name;
  final String supplier;
  final double grandTotal;
  final String postingDate;
  final String status;
}
