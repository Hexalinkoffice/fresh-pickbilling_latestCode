import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_thermal_printer/flutter_thermal_printer.dart';
import 'package:flutter_thermal_printer/utils/printer.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../Model/BillModel.dart';

class BillDetailsPage extends StatefulWidget {
  final BillResponse billResponse;

  const BillDetailsPage({Key? key, required this.billResponse})
    : super(key: key);

  @override
  State<BillDetailsPage> createState() => _BillDetailsPageState();
}

class _BillDetailsPageState extends State<BillDetailsPage> {
  final _flutterThermalPrinterPlugin = FlutterThermalPrinter.instance;
  List<Printer> printers = [];
  StreamSubscription<List<Printer>>? _devicesStreamSubscription;

  double get total => widget.billResponse.billDetails.fold(
    0.0,
    (sum, d) => sum + d.price * d.quantity,
  );

  Future<void> requestBluetoothPermissions() async {
    // Request BLE scan & connect permissions
    await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location, // Some devices still need this
    ].request();
  }

  // Get Printer List
  void startScan() async {
    _devicesStreamSubscription?.cancel();
    await _flutterThermalPrinterPlugin.getPrinters(
      connectionTypes: [ConnectionType.USB, ConnectionType.BLE],
    );
    _devicesStreamSubscription = _flutterThermalPrinterPlugin.devicesStream
        .listen((List<Printer> event) {
          setState(() {
            printers = event;
            printers.removeWhere(
              (element) => element.name == null || element.name == '',
            );
            // printers.removeWhere((element) =>
            //     element.name == null ||
            //     element.name == '' ||
            //     element.name!.toLowerCase().contains("print") == false);
          });
        });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      startScan();
    });
  }

  @override
  void dispose() {
    _devicesStreamSubscription?.cancel();
    super.dispose();
  }

  void stopScan() => _flutterThermalPrinterPlugin.stopScan();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Invoice')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Invoice Header
            Text(
              'Invoice',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade800,
              ),
            ),
            const SizedBox(height: 8),
            Text('Date: ${widget.billResponse.bill.billDate}'),
            Text('Invoice No : INV-${widget.billResponse.bill.id}'),
            Text('Invoice No : ${paymentStatus}'),
            const SizedBox(height: 20),

            // Customer Info
            Text(
              'Billed To:',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(widget.billResponse.bill.name),
            Text(widget.billResponse.bill.phoneNo),
            const SizedBox(height: 20),

            // Table Header
            Container(
              color: Colors.grey.shade300,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              child: Row(
                children: const [
                  Expanded(
                    flex: 4,
                    child: Text(
                      'Product',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text(
                      'Qty',
                      style: TextStyle(fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'Price',
                      style: TextStyle(fontWeight: FontWeight.bold),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 4),

            // Product List
            ...widget.billResponse.billDetails.map((detail) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Expanded(flex: 4, child: Text(detail.product.name)),
                    Expanded(
                      flex: 1,
                      child: Text(
                        '${detail.quantity}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        '₹${detail.price}',
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),

            const Divider(thickness: 2),

            // Total
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Total: ₹${total.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade700,
                ),
              ),
            ),

            const SizedBox(height: 20),
            Center(
              child: Text(
                'Thank you for your business!',
                style: const TextStyle(
                  fontStyle: FontStyle.italic,
                  fontSize: 16,
                ),
              ),
            ),

            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      await requestBluetoothPermissions();
                      // startScan();
                      startScan();
                    },
                    child: const Text('Get Printers'),
                  ),
                ),
                const SizedBox(width: 22),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      // startScan();
                      stopScan();
                    },
                    child: const Text('Stop Scan'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            // Printers List
            Text(
              'Printers',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: printers.length,
              itemBuilder: (context, index) {
                final printer = printers[index];
                return ListTile(
                  title: Text(printer.name ?? 'No Name'),
                  subtitle: Text("Connected: ${printer.isConnected}"),
                  onTap: () async {
                    if (printer.isConnected ?? false) {
                      await _flutterThermalPrinterPlugin.disconnect(printer);
                    } else {
                      await _flutterThermalPrinterPlugin.connect(printer);
                      await Future.delayed(const Duration(seconds: 1));
                    }
                    debugPrint("Printer present : " + printer.name.toString());
                    startScan();
                  },
                  trailing: IconButton(
                    icon: const Icon(Icons.print),
                    onPressed: () async {
                      final data = await _generateReceipt(
                        type: printers[index].connectionTypeString,
                      );
                      await _flutterThermalPrinterPlugin.printData(
                        printers[index],
                        data,
                        longData: true,
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String get paymentStatus =>
      widget.billResponse.bill.paid ? "Paid" : "Not Paid";

  Future<List<int>> _generateReceipt({String? type}) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);

    List<int> bytes = [];

    // Shop/Brand Header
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

    // Invoice Info
    bytes += generator.text('Date: ${widget.billResponse.bill.billDate}');
    bytes += generator.text('Invoice No: INV-${widget.billResponse.bill.id}');
    bytes += generator.text('Payment Status: ${paymentStatus}');
    bytes += generator.hr();

    // Customer Info
    bytes += generator.text('Billed To:', styles: const PosStyles(bold: true));
    bytes += generator.text(widget.billResponse.bill.name);
    bytes += generator.text(widget.billResponse.bill.phoneNo);
    bytes += generator.hr();

    // Table Header
    bytes += generator.row([
      PosColumn(text: 'Product', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
        text: 'Qty',
        width: 2,
        styles: const PosStyles(align: PosAlign.center, bold: true),
      ),
      PosColumn(
        text: 'Price',
        width: 4,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);

    // Products
    for (var detail in widget.billResponse.billDetails) {
      bytes += generator.row(
          [
        PosColumn(text: detail.product.name, width: 6),
        PosColumn(
          text: '${detail.quantity}',
          width: 2,
          styles: const PosStyles(align: PosAlign.center),
        ),
        PosColumn(
          text: '${detail.price.toStringAsFixed(2)}',
          width: 4,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    bytes += generator.hr();

    // Total
    final total = widget.billResponse.billDetails.fold<double>(
      0,
      (sum, d) => sum + d.price * d.quantity,
    );
    bytes += generator.row([
      PosColumn(text: 'Total', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
        text: '${total.toStringAsFixed(2)}',
        width: 6,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);

    bytes += generator.hr();

    // Footer
    bytes += generator.text(
      'Thank you for your business!',
      styles: const PosStyles(align: PosAlign.center),
    );

    if (type != null) {
      bytes += generator.text(
        'Printer: $type',
        styles: const PosStyles(align: PosAlign.center),
      );
    }

    bytes += generator.feed(2);
    bytes += generator.cut();

    return bytes;
  }
}
