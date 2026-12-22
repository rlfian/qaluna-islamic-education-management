import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../services/tpq_repository.dart';
import '../../widgets/qaluna_widgets.dart';

/// The PIN that opens Infaq and Kas on a borrowed phone.
abstract final class KunciKeuangan {
  static const _hashKey = 'qaluna_app_lock_pin_hash';

  static String _hash(String pin) => sha256.convert(utf8.encode(pin)).toString();

  static Future<bool> punyaPin() async => (await SharedPreferences.getInstance()).getString(_hashKey) != null;

  static Future<bool> cocok(String pin) async =>
      (await SharedPreferences.getInstance()).getString(_hashKey) == _hash(pin);

  static Future<void> pasang(TpqRepository repo, String pin) async {
    await (await SharedPreferences.getInstance()).setString(_hashKey, _hash(pin));
    await _simpan(repo, true);
  }

  static Future<void> matikan(TpqRepository repo) => _simpan(repo, false);

  static Future<void> _simpan(TpqRepository repo, bool on) async {
    final p = await repo.getProfile();
    await repo.upsertProfile(namaTpq: p?['nama_tpq'] as String? ?? 'TPQ', appLockEnabled: on);
  }

  /// Fingerprint, face or the phone's own screen lock.
  static Future<bool> cekPemilikHp(String alasan, {bool biometrikSaja = false}) async {
    try {
      final auth = LocalAuthentication();
      if (biometrikSaja ? !(await auth.getAvailableBiometrics()).isNotEmpty : !await auth.isDeviceSupported()) return false;
      return await auth.authenticate(
        localizedReason: alasan,
        options: AuthenticationOptions(biometricOnly: biometrikSaja, stickyAuth: true),
      );
    } catch (_) {
      return false;
    }
  }
}

/// Asks for the finance PIN. PINs made in older versions have 4 to 6 digits.
class PinKeuanganView extends StatefulWidget {
  final TpqRepository repo;
  final String title;
  final VoidCallback onBack;
  final VoidCallback onOpen;

  const PinKeuanganView({super.key, required this.repo, required this.title, required this.onBack, required this.onOpen});

  @override
  State<PinKeuanganView> createState() => _PinKeuanganViewState();
}

class _PinKeuanganViewState extends State<PinKeuanganView> {
  String _pin = '';
  bool _salah = false;

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  Future<void> _mulai() async {
    if (!await KunciKeuangan.punyaPin() ||
        await KunciKeuangan.cekPemilikHp('Buka Infaq dan Kas', biometrikSaja: true)) {
      if (mounted) widget.onOpen();
    }
  }

  Future<void> _ketik(String k) async {
    setState(() {
      _salah = false;
      if (k.isEmpty) {
        if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
      } else if (_pin.length < 6) {
        _pin += k;
      }
    });
    if (k.isEmpty || _pin.length < 4) return;
    final coba = _pin;
    if (await KunciKeuangan.cocok(coba)) {
      if (mounted) widget.onOpen();
    } else if (coba.length == 6 && mounted) {
      setState(() {
        _pin = '';
        _salah = true;
      });
    } else if (mounted) {
      setState(() => _salah = true);
    }
  }

  Future<void> _lupa() async {
    if (!await KunciKeuangan.cekPemilikHp('Pastikan ini pemilik HP sebelum membuat PIN baru')) {
      if (mounted) {
        await showActionMessage(
          context,
          'PIN baru hanya bisa dibuat setelah kunci layar HP ini dibuka. Pasang dulu kunci layar di Setelan HP, lalu coba lagi.',
          title: 'Belum bisa membuat PIN baru',
        );
      }
      return;
    }
    if (!mounted) return;
    final pin = await mintaPinBaru(context, 'PIN keuangan baru');
    if (pin == null) return;
    await KunciKeuangan.pasang(widget.repo, pin);
    if (mounted) widget.onOpen();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Column(
      children: [
        BilahKembali(widget.title, onBack: widget.onBack),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
            child: Column(
              children: [
                const FittedBox(fit: BoxFit.scaleDown, child: Tx('Masukkan PIN keuangan', size: 28, weight: w8)),
                const SizedBox(height: 32),
                Semantics(
                  label: '${_pin.length} angka terisi',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < (_pin.length > 4 ? _pin.length : 4); i++)
                        Container(
                          width: 20,
                          height: 20,
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: i < _pin.length ? (_salah ? w.danger : w.ink) : null,
                            border: Border.all(color: _salah ? w.danger : w.ink, width: 2),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_salah)
                  Semantics(liveRegion: true, child: Tx('PIN belum cocok. Hapus lalu coba lagi.', weight: w6, color: w.danger)),
                Tautan('Lupa PIN', _lupa, color: w.ink),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), child: PapanAngka(onKey: _ketik, gap: 8)),
        ),
      ],
    );
  }
}

/// Opens [PinKeuanganView] as its own page; true once unlocked.
Future<bool> bukaKunciKeuangan(BuildContext context, TpqRepository repo, String title) async =>
    await buka<bool>(
      context,
      Builder(
        builder: (ctx) => Scaffold(
          body: PinKeuanganView(
            repo: repo,
            title: title,
            onBack: () => Navigator.pop(ctx, false),
            onOpen: () => Navigator.pop(ctx, true),
          ),
        ),
      ),
    ) ??
    false;

/// Four new digits, or null when cancelled.
Future<String?> mintaPinBaru(BuildContext context, String title, {String? help, String simpan = 'Simpan'}) {
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Shown as typed: there is no second entry to catch a slip.
              KotakKode(controller: ctrl, label: title, autofocus: true, onChanged: (_) => setD(() {})),
              const SizedBox(height: 12),
              Tx.sub(help ?? 'Pilih 4 angka yang mudah kamu ingat.'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(onPressed: ctrl.text.length == 4 ? () => Navigator.pop(ctx, ctrl.text) : null, child: Text(simpan)),
        ],
      ),
    ),
  );
}
