import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 1. Currency Provider
class CurrencyNotifier extends StateNotifier<String> {
  CurrencyNotifier() : super('\$') {
    _loadCurrency();
  }

  Future<void> _loadCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCurrency = prefs.getString('currency_symbol');
    if (savedCurrency != null) {
      state = savedCurrency;
    }
  }

  Future<void> updateCurrency(String symbol) async {
    state = symbol;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currency_symbol', symbol);
  }
}

final currencyProvider = StateNotifierProvider<CurrencyNotifier, String>((ref) {
  return CurrencyNotifier();
});

// 2. Store Name Provider
class StoreNameNotifier extends StateNotifier<String> {
  StoreNameNotifier() : super('Umar Pos') {
    _loadName();
  }

  Future<void> _loadName() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString('store_name');
    if (savedName != null) {
      state = savedName;
    }
  }

  Future<void> updateName(String name) async {
    state = name;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('store_name', name);
  }
}

final storeNameProvider =
    StateNotifierProvider<StoreNameNotifier, String>((ref) {
  return StoreNameNotifier();
});

// 3. Session Timeout Provider
class SessionTimeoutNotifier extends StateNotifier<int> {
  SessionTimeoutNotifier() : super(15) {
    _loadTimeout();
  }

  Future<void> _loadTimeout() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt('session_timeout_minutes');
    if (saved != null) state = saved;
  }

  Future<void> updateTimeout(int minutes) async {
    state = minutes;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('session_timeout_minutes', minutes);
  }
}

final sessionTimeoutProvider =
    StateNotifierProvider<SessionTimeoutNotifier, int>((ref) {
  return SessionTimeoutNotifier();
});

// 4. Theme Mode Provider
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.light);

// 5. Tax Rate Provider
class TaxRateNotifier extends StateNotifier<double> {
  TaxRateNotifier() : super(0.0) {
    _loadTaxRate();
  }

  Future<void> _loadTaxRate() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble('tax_rate');
    if (saved != null) state = saved;
  }

  Future<void> updateTaxRate(double rate) async {
    state = rate;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('tax_rate', rate);
  }
}

final taxRateProvider = StateNotifierProvider<TaxRateNotifier, double>((ref) {
  return TaxRateNotifier();
});

// 6. Print Behavior Provider (0 = Never, 1 = Ask, 2 = Always)
class PrintBehaviorNotifier extends StateNotifier<int> {
  PrintBehaviorNotifier() : super(1) {
    // Default to "Ask"
    _loadSetting();
  }

  Future<void> _loadSetting() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt('print_behavior');
    if (saved != null) state = saved;
  }

  Future<void> updateBehavior(int behavior) async {
    state = behavior;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('print_behavior', behavior);
  }
}

final printBehaviorProvider =
    StateNotifierProvider<PrintBehaviorNotifier, int>((ref) {
  return PrintBehaviorNotifier();
});
