import 'package:flutter_thermal_printer/flutter_thermal_printer.dart';
import 'package:flutter_thermal_printer/utils/printer.dart';

class PrintService {
  Future<List<Printer>> getPrinters({
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final found = <Printer>[];

    // Subscribe to the discovery stream. Every event carries the
    // up-to-date full list of discovered printers.
    final sub = FlutterThermalPrinter.instance.devicesStream.listen((devices) {
      found
        ..clear()
        ..addAll(devices);
    });

    try {
      // Kick off the scan. Plugin returns Future<void>.
      await FlutterThermalPrinter.instance.getPrinters();
      // Wait for discoveries to arrive.
      await Future.delayed(timeout);
      try {
        await FlutterThermalPrinter.instance.stopScan();
      } catch (_) {
        // Some platforms don't expose stopScan().
      }
    } catch (_) {
      // On unsupported platforms, swallow and return what we have.
    } finally {
      await sub.cancel();
    }

    return found;
  }

  Future<bool> connect(Printer printer) async {
    return await FlutterThermalPrinter.instance.connect(printer);
  }

  Future<void> printReceipt({
    required String storeName,
    required String invoiceNumber,
    required List<Map<String, dynamic>> items,
    required double total,
    required double discount,
    required double tax,
    required String paymentMethod,
    required String currency,
    required Printer printer,
  }) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);
    List<int> bytes = [];

    bytes += generator.text(
      storeName,
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );
    bytes += generator.text('--------------------------------',
        styles: const PosStyles(align: PosAlign.center));
    bytes += generator.text('Invoice #: $invoiceNumber');
    bytes +=
        generator.text('Date: ${DateTime.now().toString().substring(0, 19)}');
    bytes += generator.text('--------------------------------');

    for (var item in items) {
      bytes += generator.text(item['name']);
      bytes += generator.row([
        PosColumn(
          text: '  ${item['qty']} x $currency${item['price']}',
          width: 6,
        ),
        PosColumn(
          text: '$currency${item['total']}',
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    bytes += generator.text('--------------------------------');

    if (discount > 0) {
      bytes += generator.row([
        PosColumn(text: 'Discount', width: 6),
        PosColumn(
          text: '-$currency${discount.toStringAsFixed(2)}',
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }
    if (tax > 0) {
      bytes += generator.row([
        PosColumn(text: 'Tax', width: 6),
        PosColumn(
          text: '$currency${tax.toStringAsFixed(2)}',
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    bytes += generator.row([
      PosColumn(
        text: 'TOTAL',
        width: 6,
        styles: const PosStyles(bold: true),
      ),
      PosColumn(
        text: '$currency${total.toStringAsFixed(2)}',
        width: 6,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);

    bytes += generator.text('Payment: $paymentMethod');
    bytes += generator.text('--------------------------------');
    bytes += generator.text('Thank you for shopping!',
        styles: const PosStyles(align: PosAlign.center));
    bytes += generator.feed(2);
    bytes += generator.cut();

    await FlutterThermalPrinter.instance.printData(printer, bytes);
  }
}
