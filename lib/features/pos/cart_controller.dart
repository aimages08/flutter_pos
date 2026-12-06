import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'sale_service.dart'; // for SaleLine

class CartItem {
  final int productId;
  final String name;
  final double unitPrice;
  int quantity;

  CartItem({
    required this.productId,
    required this.name,
    required this.unitPrice,
    this.quantity = 1,
  });

  double get total => unitPrice * quantity;

  CartItem copyWith({int? quantity}) => CartItem(
        productId: productId,
        name: name,
        unitPrice: unitPrice,
        quantity: quantity ?? this.quantity,
      );
}

class CartState {
  final List<CartItem> items;
  final double discount;
  final double tax;

  const CartState({
    this.items = const [],
    this.discount = 0,
    this.tax = 0,
  });

  double get subtotal => items.fold(0.0, (sum, item) => sum + item.total);

  double get total => subtotal - discount + tax;

  CartState copyWith({
    List<CartItem>? items,
    double? discount,
    double? tax,
  }) =>
      CartState(
        items: items ?? this.items,
        discount: discount ?? this.discount,
        tax: tax ?? this.tax,
      );

  /// Converts the current cart to a list of SaleLine for the payment dialog.
  List<SaleLine> toSaleLines() => items
      .map((ci) => SaleLine(
            productId: ci.productId,
            name: ci.name,
            unitPrice: ci.unitPrice,
            quantity: ci.quantity,
          ))
      .toList();
}

class CartController extends StateNotifier<CartState> {
  CartController() : super(const CartState());

  void addItem({
    required int productId,
    required String name,
    required double unitPrice,
  }) {
    final existing = state.items.indexWhere((i) => i.productId == productId);
    if (existing >= 0) {
      final updated = [...state.items];
      updated[existing] =
          updated[existing].copyWith(quantity: updated[existing].quantity + 1);
      state = state.copyWith(items: updated);
    } else {
      state = state.copyWith(items: [
        ...state.items,
        CartItem(productId: productId, name: name, unitPrice: unitPrice),
      ]);
    }
  }

  void updateQuantity(int productId, int newQty) {
    if (newQty <= 0) {
      state = state.copyWith(
        items: state.items.where((i) => i.productId != productId).toList(),
      );
      return;
    }
    state = state.copyWith(
      items: state.items
          .map((i) =>
              i.productId == productId ? i.copyWith(quantity: newQty) : i)
          .toList(),
    );
  }

  void setDiscount(double value) => state = state.copyWith(discount: value);

  void setTax(double value) => state = state.copyWith(tax: value);

  void clear() => state = const CartState();
}

final cartProvider = StateNotifierProvider<CartController, CartState>(
  (ref) => CartController(),
);
