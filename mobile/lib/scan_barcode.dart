import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

Future<String?> scanBarcode(
  BuildContext context,
  String title, {
  required String manualLabel,
  required String cameraUnavailable,
}) {
  bool found = false;
  return Navigator.push<String>(
    context,
    MaterialPageRoute(
      builder: (ctx) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: MobileScanner(
          errorBuilder: (context, error) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(cameraUnavailable, textAlign: TextAlign.center),
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.search),
                    label: Text(manualLabel),
                  ),
                ],
              ),
            ),
          ),
          onDetect: (capture) {
            final code = capture.barcodes.firstOrNull?.rawValue;
            if (!found && code != null && code.isNotEmpty) {
              found = true;
              Navigator.pop(ctx, code);
            }
          },
        ),
      ),
    ),
  );
}
