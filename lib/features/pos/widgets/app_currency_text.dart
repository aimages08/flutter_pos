import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../features/settings/settings_providers.dart'; // Fixed path

class AppCurrencyText extends ConsumerWidget {
  final double amount;
  final TextStyle? style;

  const AppCurrencyText(this.amount, {super.key, this.style});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // This watches the settings and updates the UI instantly if changed
    final currency = ref.watch(currencyProvider);
    return Text(
      '$currency${amount.toStringAsFixed(2)}',
      style: style,
    );
  }
}
