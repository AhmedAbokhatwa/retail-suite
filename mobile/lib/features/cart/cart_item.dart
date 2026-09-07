class CartItem {
  const CartItem({
    required this.itemCode,
    required this.itemName,
    required this.rate,
    required this.qty,
    this.uom,
    this.actualQty,
    this.itemGroup,
    this.imageUrl,
  });

  final String itemCode;
  final String itemName;
  final double rate;
  final double qty;
  final String? uom;

  // Display-only fields for the Products list (BACKLOG M-030) — not
  // used by any cart total/quantity math.
  final double? actualQty;
  final String? itemGroup;
  final String? imageUrl;

  double get lineTotal => rate * qty;

  CartItem copyWith({double? qty}) => CartItem(
        itemCode: itemCode,
        itemName: itemName,
        rate: rate,
        qty: qty ?? this.qty,
        uom: uom,
        actualQty: actualQty,
        itemGroup: itemGroup,
        imageUrl: imageUrl,
      );
}
