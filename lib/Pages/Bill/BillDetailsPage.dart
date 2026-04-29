import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_thermal_printer/flutter_thermal_printer.dart';
import 'package:flutter_thermal_printer/utils/printer.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../Model/BillDerailsModel.dart';
import '../../Services/ApiServices.dart';

class BillDetailsPage extends StatefulWidget {
  final int billId;
  /// When true the print sheet opens automatically after the bill loads.
  final bool autoPrint;

  const BillDetailsPage({Key? key, required this.billId, this.autoPrint = false})
      : super(key: key);

  @override
  State<BillDetailsPage> createState() => _BillDetailsPageState();
}

class _BillDetailsPageState extends State<BillDetailsPage> {
  late Future<BillDetailsResponse> _billFuture;
  bool? isPaid;

  // ── Thermal printer ─────────────────────────────────────────────────────────
  final _printer = FlutterThermalPrinter.instance;
  List<Printer> _printers = [];
  StreamSubscription<List<Printer>>? _printerSub;
  bool _scanning = false;
  // Called by _startScan to also rebuild the print sheet when it is open
  VoidCallback? _rebuildSheet;

  @override
  void initState() {
    super.initState();
    _billFuture = ApiService.fetchBillDetails(widget.billId);
    if (widget.autoPrint) {
      // Open print sheet once the bill data is loaded
      _billFuture.then((res) {
        if (mounted) _showPrintSheet(res.bill);
      });
    }
  }

  @override
  void dispose() {
    _printerSub?.cancel();
    super.dispose();
  }

  // ── Printer helpers ─────────────────────────────────────────────────────────

  Future<void> _requestPermissions() async {
    await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();
  }

  void _startScan() {
    _printerSub?.cancel();
    setState(() {
      _scanning = true;
      _printers = [];
    });
    _printer.getPrinters(
        connectionTypes: [ConnectionType.USB, ConnectionType.BLE]);
    _printerSub = _printer.devicesStream.listen((list) {
      if (mounted) {
        setState(() {
          _printers = list
              .where((p) => p.name != null && p.name!.isNotEmpty)
              .toList();
          _scanning = false;
        });
        _rebuildSheet?.call();
      }
    });
  }

  void _stopScan() {
    _printer.stopScan();
    setState(() => _scanning = false);
  }

  Future<List<int>> _generateReceipt(BillDetails bill, {String? printerType}) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    List<int> bytes = [];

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

    bytes += generator.text('Date: ${bill.billDate}');
    bytes += generator.text('Invoice No: INV-${bill.id}');
    bytes += generator.text(
        'Payment: ${bill.paid ? "Paid" : "Not Paid"}');
    bytes += generator.hr();

    bytes +=
        generator.text('Billed To:', styles: const PosStyles(bold: true));
    bytes += generator.text(bill.name);
    bytes += generator.text(bill.phoneNo);
    bytes += generator.hr();

    bytes += generator.row([
      PosColumn(
          text: 'Product', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
          text: 'Qty',
          width: 2,
          styles: const PosStyles(align: PosAlign.center, bold: true)),
      PosColumn(
          text: 'Price',
          width: 4,
          styles: const PosStyles(align: PosAlign.right, bold: true)),
    ]);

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

    bytes += generator.row([
      PosColumn(
          text: 'Total', width: 6, styles: const PosStyles(bold: true)),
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
    if (printerType != null) {
      bytes += generator.text('Printer: $printerType',
          styles: const PosStyles(align: PosAlign.center));
    }
    bytes += generator.feed(2);
    bytes += generator.cut();

    return bytes;
  }

  void _showPrintSheet(BillDetails bill) {
    // Start scanning when sheet opens
    _requestPermissions().then((_) => _startScan());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          _rebuildSheet = () {
            if (ctx.mounted) setSheetState(() {});
          };

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Print Bill',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: _scanning
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.bluetooth_searching, size: 16),
                        label: Text(_scanning ? 'Scanning…' : 'Scan Printers'),
                        onPressed: _scanning ? null : _startScan,
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () {
                        _stopScan();
                        setSheetState(() {});
                      },
                      child: const Text('Stop'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_printers.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: Text('No printers found yet.')),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _printers.length,
                    itemBuilder: (_, i) {
                      final p = _printers[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          p.connectionTypeString == 'USB'
                              ? Icons.usb
                              : Icons.bluetooth,
                          color: Colors.indigo,
                        ),
                        title: Text(p.name ?? 'Unknown'),
                        subtitle: Text(
                            '${p.connectionTypeString}  •  ${p.isConnected ?? false ? "Connected" : "Not connected"}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Connect / disconnect toggle
                            TextButton(
                              onPressed: () async {
                                if (p.isConnected ?? false) {
                                  await _printer.disconnect(p);
                                } else {
                                  await _printer.connect(p);
                                  await Future.delayed(
                                      const Duration(seconds: 1));
                                }
                                _startScan();
                                setSheetState(() {});
                              },
                              child: Text(
                                  (p.isConnected ?? false)
                                      ? 'Disconnect'
                                      : 'Connect',
                                  style: const TextStyle(fontSize: 12)),
                            ),
                            // Print button
                            IconButton(
                              icon: const Icon(Icons.print, color: Colors.indigo),
                              tooltip: 'Print',
                              onPressed: () async {
                                try {
                                  // Connect first if not already connected
                                  if (!(p.isConnected ?? false)) {
                                    await _printer.connect(p);
                                    await Future.delayed(
                                        const Duration(seconds: 2));
                                    _startScan();
                                  }
                                  final data = await _generateReceipt(
                                    bill,
                                    printerType: p.connectionTypeString,
                                  );
                                  await _printer.printData(p, data,
                                      longData: true);
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Sent to printer')),
                                    );
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text('Print failed: $e')),
                                    );
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    ).whenComplete(() {
      _rebuildSheet = null;
      _stopScan();
    });
  }

  // ── Payment status ───────────────────────────────────────────────────────────

  void _updatePaymentStatus(int billId, bool paid) async {
    try {
      final success = await ApiService.updatePaymentStatus(billId, paid ? 1 : 0);
      if (success) {
        setState(() => isPaid = paid);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Payment status updated successfully!"),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to update payment status.")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Bill Details")),
      floatingActionButton: FutureBuilder<BillDetailsResponse>(
        future: _billFuture,
        builder: (_, snapshot) {
          if (!snapshot.hasData) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: () => _showPrintSheet(snapshot.data!.bill),
            icon: const Icon(Icons.print),
            label: const Text('Print'),
            backgroundColor: Colors.indigo,
          );
        },
      ),
      body: FutureBuilder<BillDetailsResponse>(
        future: _billFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          final bill = snapshot.data!.bill;
          if (isPaid == null) isPaid = bill.paid;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Center(
                  child: Text(
                    "FRESH AND PICKS",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade800,
                        ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    "Invoice",
                    style:
                        TextStyle(fontSize: 18, color: Colors.grey.shade700),
                  ),
                ),
                const Divider(thickness: 2),

                // Bill Info
                Text("Invoice No: INV-${bill.id}",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text("Date: ${bill.billDate}"),
                Text("Branch: ${bill.branchId}"),

                const SizedBox(height: 12),

                // Payment Status Toggle
                Row(
                  children: [
                    const Text("Payment Status: "),
                    Switch(
                      value: isPaid!,
                      onChanged: (val) => _updatePaymentStatus(bill.id, val),
                    ),
                    Text(isPaid! ? "Paid ✅" : "Not Paid ❌"),
                  ],
                ),

                const Divider(thickness: 2),
                const SizedBox(height: 16),

                // Customer Info
                const Text(
                  "Billed To:",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(bill.name),
                Text(bill.phoneNo),
                const Divider(thickness: 2),

                // Product Table header
                Container(
                  color: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(
                      vertical: 8, horizontal: 6),
                  child: Row(
                    children: const [
                      Expanded(flex: 4, child: Text("Product")),
                      Expanded(
                          flex: 2,
                          child: Text("Qty",
                              textAlign: TextAlign.center)),
                      Expanded(
                          flex: 3,
                          child: Text("Price",
                              textAlign: TextAlign.right)),
                    ],
                  ),
                ),

                ...bill.details.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 4, horizontal: 6),
                    child: Row(
                      children: [
                        Expanded(
                            flex: 4, child: Text(item.product.name)),
                        Expanded(
                          flex: 2,
                          child: Text("${item.quantity}",
                              textAlign: TextAlign.center),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                              "₹${item.price.toStringAsFixed(2)}",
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
                    "Total: ₹${bill.total.toStringAsFixed(2)}",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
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
