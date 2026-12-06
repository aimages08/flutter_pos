import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../settings/settings_providers.dart'; // <-- Added

class CartItem {
  final Product product;
  int quantity;

  CartItem({required this.product, this.quantity = 1});

  double get totalPrice => product.sellingPrice * quantity;
}

class CartState {
  final List<CartItem> items;
  final double discountValue;
  final bool isPercentage;
  final double taxRate;
  final Customer? selectedCustomer;

  CartState({
    this.items = const [],
    this.discountValue = 0.0,
    this.isPercentage = false,
    this.taxRate = 0.0,
    this.selectedCustomer,
  });

  double get subtotal => items.fold(0, (sum, item) => sum + item.totalPrice);

  double get calculatedDiscount {
    if (discountValue <= 0) return 0.0;
    return isPercentage ? (subtotal * (discountValue / 100)) : discountValue;
  }

  double get taxAmount => (subtotal - calculatedDiscount) * (taxRate / 100);
  double get total => subtotal - calculatedDiscount + taxAmount;

  CartState copyWith({
    List<CartItem>? items,
    double? discountValue,
    bool? isPercentage,
    double? taxRate,
    Customer? selectedCustomer,
    bool clearCustomer = false,
  }) {
    return CartState(
      items: items ?? this.items,
      discountValue: discountValue ?? this.discountValue,
      isPercentage: isPercentage ?? this.isPercentage,
      taxRate: taxRate ?? this.taxRate,
      selectedCustomer:
          clearCustomer ? null : (selectedCustomer ?? this.selectedCustomer),
    );
  }
}

class PosController extends StateNotifier<CartState> {
  final AppDatabase db;

  PosController(this.db, {double initialTaxRate = 0.0})
      : super(CartState(taxRate: initialTaxRate));

  void setCustomer(Customer? customer) {
    if (customer == null) {
      state = state.copyWith(clearCustomer: true);
    } else {
      state = state.copyWith(selectedCustomer: customer);
    }
  }

  void addProduct(Product product) {
    final existingIndex =
        state.items.indexWhere((item) => item.product.id == product.id);

    if (existingIndex >= 0) {
      final updatedItems = List<CartItem>.from(state.items);
      updatedItems[existingIndex].quantity++;
      state = state.copyWith(items: updatedItems);
    } else {
      state = state.copyWith(
        items: [...state.items, CartItem(product: product)],
      );
    }
  }

  Future<bool> addProductByBarcode(String barcode) async {
    final product = await (db.select(db.products)
          ..where((p) => p.barcode.equals(barcode)))
        .getSingleOrNull();

    if (product != null) {
      addProduct(product);
      return true;
    }
    return false;
  }

  void removeProduct(Product product) {
    final updatedItems =
        state.items.where((item) => item.product.id != product.id).toList();
    state = state.copyWith(items: updatedItems);
  }

  void updateQuantity(Product product, int newQuantity) {
    if (newQuantity <= 0) {
      removeProduct(product);
      return;
    }

    final updatedItems = state.items.map((item) {
      if (item.product.id == product.id) {
        item.quantity = newQuantity;
      }
      return item;
    }).toList();

    state = state.copyWith(items: updatedItems);
  }

  void applyDiscount(double value, bool isPercentage) {
    state = state.copyWith(discountValue: value, isPercentage: isPercentage);
  }

  void clearCart() {
    state = CartState(taxRate: state.taxRate); // Keep tax rate on clear
  }

  Future<void> checkout(int userId, String paymentMethod) async {
    if (state.items.isEmpty) return;

    await db.completeSale(
      items: state.items.map((cartItem) {
        return SaleItemsCompanion.insert(
          saleId: 0,
          productId: cartItem.product.id,
          quantity: cartItem.quantity,
          unitPrice: cartItem.product.sellingPrice,
          totalPrice: cartItem.totalPrice,
        );
      }).toList(),
      total: state.total,
      paymentMethod: paymentMethod,
      userId: userId,
      customerId: state.selectedCustomer?.id,
    );

    clearCart();
  }
}

final posControllerProvider =
    StateNotifierProvider<PosController, CartState>((ref) {
  final db = ref.watch(databaseProvider);
  final taxRate = ref.watch(taxRateProvider); // <-- Injects tax rate
  return PosController(db, initialTaxRate: taxRate);
});

final posSearchQueryProvider = StateProvider<String>((ref) => '');
