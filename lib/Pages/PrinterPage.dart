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
