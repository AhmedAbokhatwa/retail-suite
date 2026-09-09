class SalesInvoiceSummary {
  const SalesInvoiceSummary({
    required this.name,
    required this.customer,
    required this.grandTotal,
    required this.outstandingAmount,
    required this.postingDate,
    required this.status,
  });

  final String name;
  final String customer;
  final double grandTotal;
  final double outstandingAmount;
  final String postingDate;
  final String status; // Draft / Unpaid / Paid / Partly Paid / Overdue / Cancelled
}
