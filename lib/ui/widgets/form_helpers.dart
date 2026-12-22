import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/wa_service.dart';

/// Explains why an action did not run. A dialog is used because a SnackBar is
/// hidden behind open bottom sheets and dialogs.
Future<void> showActionMessage(BuildContext context, String message, {String title = 'Periksa lagi'}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Mengerti')),
      ],
    ),
  );
}

/// Yes or no before something that cannot be taken back.
Future<bool> tanyakan(BuildContext context, String title, String message, String ya) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ya),
          ),
        ],
      ),
    ) ??
    false;

/// Ignores extra taps while an action is still running.
class TapGuard {
  bool _busy = false;

  Future<void> run(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    try {
      await action();
    } finally {
      _busy = false;
    }
  }
}

/// Message for an unusable WhatsApp number, or null when empty or valid.
String? waNumberProblem(String raw) => raw.trim().isEmpty || WaService.normalizeWaNumber(raw) != null
    ? null
    : 'Nomor WhatsApp tidak valid. Contoh: 081234567890.';

/// Asks the Kepala to create the PIN for this phone. Returns null on cancel.
Future<String?> showCreatePinDialog(BuildContext context, {required String namaTpq}) {
  final pinCtrl = TextEditingController();
  final ulangiCtrl = TextEditingController();
  String? pinError;
  String? ulangiError;
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: const Text('Buat PIN kepala'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('PIN ini melindungi data $namaTpq di HP ini.'),
              const SizedBox(height: 12),
              TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: InputDecoration(labelText: 'PIN baru (4 sampai 6 angka)', errorText: pinError, errorMaxLines: 2),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: ulangiCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: InputDecoration(labelText: 'Ulangi PIN', errorText: ulangiError),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(
            onPressed: () {
              final pin = pinCtrl.text.trim();
              final valid = RegExp(r'^\d{4,6}$').hasMatch(pin);
              final sama = pin == ulangiCtrl.text.trim();
              if (!valid || !sama) {
                setD(() {
                  pinError = valid ? null : 'Isi 4 sampai 6 angka.';
                  ulangiError = valid && !sama ? 'PIN-nya belum sama.' : null;
                });
                return;
              }
              Navigator.pop(ctx, pin);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
}

/// Writes [isi] to a temporary file and opens the phone's share sheet.
Future<void> bagikanBerkas(String nama, String isi, String teks) async {
  final file = File(p.join((await getTemporaryDirectory()).path, nama));
  await file.writeAsString(isi);
  await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], text: teks));
}
