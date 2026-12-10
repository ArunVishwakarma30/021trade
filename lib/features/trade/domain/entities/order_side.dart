/// Direction of an order; [label] is the user-facing text.
enum OrderSide {
  buy('Buy'),
  sell('Sell');

  const OrderSide(this.label);

  final String label;
}
