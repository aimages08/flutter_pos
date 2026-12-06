import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppSettings {
  final String currencySymbol;
  final String storeName;

  AppSettings({
    this.currencySymbol = 'Rs (PKR/INR)', // Default matching your screenshot
    this.storeName = 'Umar Pos',
  });

  AppSettings copyWith({
    String? currencySymbol,
    String? storeName,
  }) {
    return AppSettings(
      currencySymbol: currencySymbol ?? this.currencySymbol,
      storeName: storeName ?? this.storeName,
    );
  }
}

class SettingsController extends StateNotifier<AppSettings> {
  SettingsController() : super(AppSettings());

  void updateCurrency(String symbol) {
    state = state.copyWith(currencySymbol: symbol);
  }

  void updateStoreName(String name) {
    state = state.copyWith(storeName: name);
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsController, AppSettings>((ref) {
  return SettingsController();
});

// A helper extension to format numbers based on the selected currency
extension CurrencyFormatter on double {
  String toCurrency(String symbol) {
    if (symbol.contains('Rs')) {
      return 'Rs ${toStringAsFixed(0)}'; // No decimals for PKR
    }
    return '\$${toStringAsFixed(2)}'; // 2 decimals for USD
  }
}
