// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
//
// class PribterPage extends StatefulWidget {
//   const PribterPage({super.key});
//
//   @override
//   State<PribterPage> createState() => _PribterPageState();
// }
//
// class _PribterPageState extends State<PribterPage> {
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(body: Center(child: Column(
//       children: [
//         ListView.builder(
//           itemCount: printers.length,
//           itemBuilder: (context, index) {
//             return ListTile(
//               onTap: () async {
//                 if (printers[index].isConnected ?? false) {
//                   await _flutterThermalPrinterPlugin.disconnect(printers[index]);
//                 } else {
//                   await _flutterThermalPrinterPlugin.connect(printers[index]);
//                   // Wait for the plugin to update connection state
//                   await Future.delayed(const Duration(seconds: 1));
//                 }
//                 debugPrint("Printer status : "+printers[index].toString());
//                 // Refresh the printer list from the plugin
//                 startScan(); // This updates `printers` and `isConnected` in UI
//               },
//
//               title: Text(printers[index].name ?? 'No Name'),
//               subtitle:
//               Text("Connected: ${printers[index].isConnected}"),
//               trailing: IconButton(
//                 icon: const Icon(Icons.connect_without_contact),
//                 onPressed: () async {
//                   // final data = await _generateReceipt(
//                   //   type: printers[index].connectionTypeString,
//                   // );
//                   // await _flutterThermalPrinterPlugin.printData(
//                   //   printers[index],
//                   //   data,
//                   //   longData: true,
//                   // );
//
//                   await _flutterThermalPrinterPlugin.printWidget(
//                     context,
//                     printOnBle: true,
//                     cutAfterPrinted: true,
//                     printer: printers[index],
//                     widget: receiptWidget(
//                       printers[index].connectionTypeString,
//                     ),
//                   );
//                 },
//               ),
//             );
//           },
//         ),
//       ],
//     )));
//   }
// }

import 'package:flutter/material.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:usb_esc_printer_windows/usb_esc_printer_windows.dart'
    as usb_esc_printer_windows;

import '../Model/BillDerailsModel.dart';
import '../Services/ApiServices.dart';

class UsbThermalPrinterPage extends StatefulWidget {
  final int billId;

  const UsbThermalPrinterPage({super.key, required this.billId});

  @override
  State<UsbThermalPrinterPage> createState() => _UsbThermalPrinterPageState();
}

class _UsbThermalPrinterPageState extends State<UsbThermalPrinterPage> {
  late Future<BillDetailsResponse> _billFuture;
  bool _printing = false;

  @override
  void initState() {
    super.initState();
    _billFuture = ApiService.fetchBillDetails(widget.billId);
  }

  void _showPrintPreview(BillDetails bill) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.grey.shade100,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        expand: false,
        builder: (_, scroll) => Column(
          children: [
            // Handle bar
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Print Preview',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            // Receipt card
            Expanded(
              child: SingleChildScrollView(
                controller: scroll,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 300),
                    child: Card(
                      elevation: 4,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 20),
                        child: DefaultTextStyle(
                          style: const TextStyle(
                              fontFamily: 'Courier',
                              fontSize: 13,
                              color: Colors.black),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Text(
                                'FRESH AND PICKS',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16),
                                textAlign: TextAlign.center,
                              ),
                              const Text('Invoice',
                                  textAlign: TextAlign.center),
                              const _DashedDivider(),
                              _previewRow('Date', bill.billDate),
                              _previewRow('Invoice No', 'INV-${bill.id}'),
                              _previewRow('Payment',
                                  bill.paid ? 'Paid' : 'Not Paid'),
                              const _DashedDivider(),
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text('Billed To:',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold)),
                              ),
                              Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(bill.name)),
                              Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(bill.phoneNo)),
                              const _DashedDivider(),
                              // Table header
                              Row(
                                children: const [
                                  Expanded(
                                      flex: 5,
                                      child: Text('Product',
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold))),
                                  SizedBox(
                                      width: 28,
                                      child: Text('Qty',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold))),
                                  SizedBox(
                                      width: 60,
                                      child: Text('Price',
                                          textAlign: TextAlign.right,
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold))),
                                ],
                              ),
                              const SizedBox(height: 4),
                              ...bill.details.map(
                                (item) => Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    children: [
                                      Expanded(
                                          flex: 5,
                                          child: Text(item.product.name,
                                              overflow: TextOverflow.ellipsis)),
                                      SizedBox(
                                          width: 28,
                                          child: Text('${item.quantity}',
                                              textAlign: TextAlign.center)),
                                      SizedBox(
                                          width: 60,
                                          child: Text(
                                              item.price.toStringAsFixed(2),
                                              textAlign: TextAlign.right)),
                                    ],
                                  ),
                                ),
                              ),
                              const _DashedDivider(),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Total',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14)),
                                  Text(
                                    '₹${bill.total.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14),
                                  ),
                                ],
                              ),
                              const _DashedDivider(),
                              const Text(
                                'Thank you for your business!',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontStyle: FontStyle.italic),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Confirm & Print button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: SizedBox(
                width: double.infinity,
                child: StatefulBuilder(
                  builder: (ctx, setBtn) => ElevatedButton.icon(
                    icon: _printing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.print),
                    label:
                        Text(_printing ? 'Printing…' : 'Confirm & Print'),
                    onPressed: _printing
                        ? null
                        : () async {
                            Navigator.pop(context); // close preview
                            await _printUsbReceipt(bill);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _previewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Future<void> _printUsbReceipt(BillDetails bill) async {
    setState(() => _printing = true);
    try {
      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm58, profile);
      List<int> bytes = [];

      // Header
      bytes += generator.text(
        'FRESH AND PICKS',
        styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
        ),
      );
      bytes += generator.text(
        'Invoice',
        styles: const PosStyles(align: PosAlign.center, bold: true),
      );
      bytes += generator.hr();

      // Bill info
      bytes += generator.text('Date: ${bill.billDate}');
      bytes += generator.text('Invoice No: INV-${bill.id}');
      bytes += generator.text(
          'Payment: ${bill.paid ? "Paid" : "Not Paid"}');
      bytes += generator.hr();

      // Customer
      bytes +=
          generator.text('Billed To:', styles: const PosStyles(bold: true));
      bytes += generator.text(bill.name);
      bytes += generator.text(bill.phoneNo);
      bytes += generator.hr();

      // Table header
      bytes += generator.row([
        PosColumn(
            text: 'Product',
            width: 6,
            styles: const PosStyles(bold: true)),
        PosColumn(
            text: 'Qty',
            width: 2,
            styles:
                const PosStyles(align: PosAlign.center, bold: true)),
        PosColumn(
            text: 'Price',
            width: 4,
            styles:
                const PosStyles(align: PosAlign.right, bold: true)),
      ]);

      // Items
      for (final item in bill.details) {
        bytes += generator.row([
          PosColumn(text: item.product.name, width: 6),
          PosColumn(
              text: '${item.quantity}',
              width: 2,
              styles: const PosStyles(align: PosAlign.center)),
          PosColumn(
              text: item.price.toStringAsFixed(2),
              width: 4,
              styles: const PosStyles(align: PosAlign.right)),
        ]);
      }

      bytes += generator.hr();

      // Total
      bytes += generator.row([
        PosColumn(
            text: 'Total',
            width: 6,
            styles: const PosStyles(bold: true)),
        PosColumn(
            text: bill.total.toStringAsFixed(2),
            width: 6,
            styles:
                const PosStyles(align: PosAlign.right, bold: true)),
      ]);

      bytes += generator.hr();
      bytes += generator.text(
        'Thank you for your business!',
        styles: const PosStyles(align: PosAlign.center),
      );
      bytes += generator.feed(2);
      bytes += generator.cut();

      await usb_esc_printer_windows.sendPrintRequest(
          bytes, 'POS-58 11.2.0.0');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Receipt sent to USB printer!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Print error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('USB Thermal Print')),

      body: FutureBuilder<BillDetailsResponse>(
        future: _billFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final bill = snapshot.data!.bill;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bill preview
                Center(
                  child: Text(
                    'FRESH AND PICKS',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade800,
                        ),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text('Invoice',
                      style: TextStyle(
                          fontSize: 16, color: Colors.grey.shade600)),
                ),
                const Divider(thickness: 2),
                Text('Invoice No: INV-${bill.id}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('Date: ${bill.billDate}'),
                Text('Payment: ${bill.paid ? "Paid" : "Not Paid"}'),
                const Divider(),
                const Text('Billed To:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                Text(bill.name),
                Text(bill.phoneNo),
                const Divider(thickness: 2),
                // Items header
                Container(
                  color: Colors.grey.shade200,
                  padding: const EdgeInsets.symmetric(
                      vertical: 6, horizontal: 4),
                  child: Row(
                    children: const [
                      Expanded(flex: 4, child: Text('Product')),
                      Expanded(
                          flex: 2,
                          child: Text('Qty',
                              textAlign: TextAlign.center)),
                      Expanded(
                          flex: 3,
                          child: Text('Price',
                              textAlign: TextAlign.right)),
                    ],
                  ),
                ),
                ...bill.details.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 4, horizontal: 4),
                    child: Row(
                      children: [
                        Expanded(
                            flex: 4, child: Text(item.product.name)),
                        Expanded(
                          flex: 2,
                          child: Text('${item.quantity}',
                              textAlign: TextAlign.center),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                              '₹${item.price.toStringAsFixed(2)}',
                              textAlign: TextAlign.right),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(thickness: 2),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Total: ₹${bill.total.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: _printing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.print),
                    label: Text(_printing ? 'Printing…' : 'Print Receipt'),
                    onPressed:
                        _printing ? null : () => _showPrintPreview(bill),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Receipt dashed divider ─────────────────────────────────────────────────────

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: LayoutBuilder(
        builder: (_, constraints) {
          const dashWidth = 6.0;
          const dashSpace = 4.0;
          final count =
              (constraints.maxWidth / (dashWidth + dashSpace)).floor();
          return Row(
            children: List.generate(
              count,
              (_) => Container(
                width: dashWidth,
                height: 1,
                margin: const EdgeInsets.only(right: dashSpace),
                color: Colors.black45,
              ),
            ),
          );
        },
      ),
    );
  }
}
