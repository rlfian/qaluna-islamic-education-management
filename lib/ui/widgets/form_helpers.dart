import 'package:flutter/material.dart';
import '../../services/wa_service.dart';

/// Explains why an action did not run. A dialog is used because a SnackBar is
/// hidden behind open bottom sheets and dialogs.
Future<void> showActionMessage(BuildContext context, String message, {String title = 'Periksa Kembali'}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
      ],
    ),
  );
}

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

/// Message for an invalid ayat / page range, or null when valid.
String? rangeProblem(int mulai, int selesai, int? max) {
  if (mulai >= 1 && selesai >= mulai && (max == null || selesai <= max)) return null;
  return max == null
      ? 'Isi mulai dari 1. Selesai tidak boleh kurang dari Mulai.'
      : 'Isi antara 1 dan $max. Selesai tidak boleh kurang dari Mulai.';
}

/// Edits the ayat / page range. [max] is the number of ayat in the surah.
Future<({int mulai, int selesai})?> showRangeDialog(
  BuildContext context, {
  required int mulai,
  required int selesai,
  int? max,
}) {
  final mulaiCtrl = TextEditingController(text: '$mulai');
  final selesaiCtrl = TextEditingController(text: '$selesai');
  String? error;
  return showDialog<({int mulai, int selesai})>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: Text(max == null ? 'Ubah Halaman' : 'Ubah Ayat (1-$max)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: mulaiCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Mulai'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: selesaiCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: 'Selesai', errorText: error, errorMaxLines: 3),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              final m = int.tryParse(mulaiCtrl.text.trim()) ?? 0;
              final s = int.tryParse(selesaiCtrl.text.trim()) ?? 0;
              final problem = rangeProblem(m, s, max);
              if (problem != null) {
                setD(() => error = problem);
                return;
              }
              Navigator.pop(ctx, (mulai: m, selesai: s));
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
}
