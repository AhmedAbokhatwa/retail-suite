class CartItem {
  const CartItem({
    required this.itemCode,
    required this.itemName,
    required this.rate,
    required this.qty,
    this.uom,
  });

  final String itemCode;
  final String itemName;
  final double rate;
  final double qty;
  final String? uom;

  double get lineTotal => rate * qty;

  CartItem copyWith({double? qty}) => CartItem(
        itemCode: itemCode,
        itemName: itemName,
        rate: rate,
        qty: qty ?? this.qty,
        uom: uom,
      );
}
