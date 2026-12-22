import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/cloud_sync_service.dart';
import '../../theme/warna.dart';
import 'kit.dart';

/// How joining a TPQ ended.
enum HasilGabung { batal, berhasil, kodeSalah }

/// Ustadz / Wali: join a TPQ with its code and the WhatsApp number the Kepala
/// registered.
Future<HasilGabung> gabungTpq(BuildContext context, String kode) async =>
    await buka<HasilGabung>(context, _GabungPage(kode)) ?? HasilGabung.batal;

class _GabungPage extends StatefulWidget {
  final String kode;
  const _GabungPage(this.kode);

  @override
  State<_GabungPage> createState() => _GabungPageState();
}

class _GabungPageState extends State<_GabungPage> {
  final _wa = TextEditingController();
  String _role = 'wali';
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _wa.dispose();
    super.dispose();
  }

  Future<void> _gabung() async {
    if (_busy) return;
    if (_wa.text.trim().isEmpty) {
      setState(() => _error = 'Tulis nomor WhatsApp dulu.');
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    String? pesan;
    try {
      final res = await CloudSyncService.joinTpq(kodeTpq: widget.kode, role: _role, noWa: _wa.text);
      if (!mounted) return;
      if (res.ok || res.kodeSalah) {
        Navigator.pop(context, res.ok ? HasilGabung.berhasil : HasilGabung.kodeSalah);
        return;
      }
      pesan = res.message;
    } catch (e) {
      debugPrint('Join TPQ failed: $e');
      pesan = 'Belum bisa terhubung. Periksa internet, lalu coba lagi.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = pesan;
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_busy,
        child: Halaman(
          title: widget.kode,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          actions: [Btn(_busy ? 'Memeriksa' : 'Gabung', _gabung, busy: _busy)],
          children: [
            const Tx('Gabung sebagai siapa?', size: 28, weight: w8),
            const SizedBox(height: 20),
            _peran('wali', 'Wali santri', 'Orang tua atau pengasuh'),
            const SizedBox(height: 8),
            _peran('ustadz', 'Ustadz atau ustadzah', 'Mengajar dan mencatat setoran'),
            const SizedBox(height: 24),
            Isian(
              'Nomor WhatsApp',
              controller: _wa,
              enabled: !_busy,
              error: _error,
              keyboard: TextInputType.phone,
              action: TextInputAction.done,
              formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]'))],
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _gabung(),
              help: _role == 'wali'
                  ? 'Pakai nomor yang dicatat TPQ, supaya data anakmu langsung muncul.'
                  : 'Pakai nomor yang dicatat TPQ, supaya kelasmu langsung muncul.',
            ),
          ],
        ),
      );

  Widget _peran(String value, String title, String subtitle) {
    final w = context.w;
    final on = _role == value;
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: w.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: on ? w.brand : w.ctl, width: on ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _busy ? null : () => setState(() => _role = value),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: on ? w.brand : w.ctl, width: 2),
                  ),
                  child: on
                      ? Container(width: 12, height: 12, decoration: BoxDecoration(color: w.brand, shape: BoxShape.circle))
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [Tx(title, weight: w6), Tx.sub(subtitle)],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
