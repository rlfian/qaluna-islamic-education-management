import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/surah_lookup.dart';
import '../../services/auth_service.dart';
import '../../services/cloud_sync_service.dart';
import '../../services/qris_service.dart';
import '../../services/tpq_repository.dart';
import '../widgets/qaluna_widgets.dart';
import 'kepala/kunci_keuangan.dart';
import 'kepala/santri_pages.dart';
import 'login_screen.dart';

/// Registers a new TPQ in three steps: the TPQ, its first santri, the infaq.
class SetupWizardScreen extends StatefulWidget {
  final TpqRepository repo;
  final void Function(LoginSession session) onCompleted;

  const SetupWizardScreen({super.key, required this.repo, required this.onCompleted});

  @override
  State<SetupWizardScreen> createState() => _SetupWizardScreenState();
}

class _SetupWizardScreenState extends State<SetupWizardScreen> {
  int _step = 0;
  bool _saving = false;
  final _scroll = ScrollController();

  final _namaTpq = TextEditingController();
  final _namaKepala = TextEditingController();
  final _namaTpqFocus = FocusNode();
  String? _namaTpqError;
  String _metode = 'IQRO';

  final _santri = TextEditingController();
  final _wa = TextEditingController();
  final _santriFocus = FocusNode();
  final _waFocus = FocusNode();
  String? _santriError, _waError;
  String _namaKontak = '';
  String _level = 'Iqro Jilid 1';
  int _tersimpan = 0;

  final _infaq = TextEditingController();
  final _pin = TextEditingController();

  @override
  void dispose() {
    for (final ChangeNotifier c in [
      _scroll, _namaTpq, _namaKepala, _namaTpqFocus, _santri, _wa, _santriFocus, _waFocus, _infaq, _pin, //
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _ke(int step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  int get _nominal => int.tryParse(_infaq.text.replaceAll(RegExp('[^0-9]'), '')) ?? 0;

  Future<void> _simpanProfil() => widget.repo.upsertProfile(
        namaTpq: _namaTpq.text.trim(),
        namaKepalaTpq: _namaKepala.text.trim(),
        metodeBacaanDefault: _metode,
        nominalInfaqDefault: _nominal,
      );

  /// Runs one step and tells the Kepala when it could not be saved.
  Future<void> _kerjakan(Future<void> Function() isi) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await isi();
    } catch (e) {
      debugPrint('Setup failed: $e');
      if (mounted) await showActionMessage(context, 'Belum tersimpan. Coba lagi sebentar.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _langkah1() async {
    if (_namaTpq.text.trim().isEmpty) {
      setState(() => _namaTpqError = 'Tulis nama TPQ dulu.');
      _namaTpqFocus.requestFocus();
      return;
    }
    await _kerjakan(() async {
      await _simpanProfil();
      if (_metode != 'IQRO' && _metode != 'LAINNYA') {
        _level = _level.replaceFirst(RegExp(r'^.*(?= Jilid)'), KurikulumMateri.labelMetode(_metode));
      }
      if (mounted) _ke(1);
    });
  }

  /// Saves the santri on screen. False when something has to be fixed first.
  Future<bool> _simpanSantri() async {
    final nama = _santri.text.trim();
    setState(() {
      _santriError = nama.isEmpty ? 'Tulis nama santri dulu.' : null;
      _waError = waNumberProblem(_wa.text);
    });
    if (_santriError != null || _waError != null) {
      (_santriError != null ? _santriFocus : _waFocus).requestFocus();
      return false;
    }
    // The next number in the title shows that it was saved.
    var ok = false;
    await _kerjakan(() async {
      await widget.repo.saveSantri(
        nama: nama,
        namaWali: _namaKontak.isEmpty ? 'Wali $nama' : _namaKontak,
        noWaWali: _wa.text,
        levelBacaan: _level,
      );
      _santri.clear();
      _wa.clear();
      _namaKontak = '';
      _tersimpan++;
      ok = true;
    });
    return ok;
  }

  Future<void> _langkah2() async {
    final kosong = _santri.text.trim().isEmpty && _wa.text.trim().isEmpty;
    if (kosong && _tersimpan > 0 || await _simpanSantri()) {
      if (mounted) _ke(2);
    }
  }

  Future<void> _selesai() => _kerjakan(() async {
        // One PIN for the Kepala: it signs in on this phone and opens the money pages.
        await AuthService.setKepalaPin(_pin.text);
        await _simpanProfil();
        await KunciKeuangan.pasang(widget.repo, _pin.text);
        final p = await widget.repo.getProfile();
        final user = CloudSyncService.isConfigured ? CloudSyncService.client?.auth.currentUser : null;
        if (user != null) {
          try {
            await CloudSyncService.registerNewTpqInCloud(
              kodeTpq: p!['kode_tpq'] as String,
              namaTpq: _namaTpq.text.trim(),
              namaKepala: _namaKepala.text.trim(),
              alamat: '',
              metodeDefault: _metode,
              nominalInfaqDefault: _nominal,
            );
            await CloudSyncService.syncLocalToCloud(widget.repo);
          } catch (e) {
            // The Kepala's phone tries again every time the app syncs.
            debugPrint('Cloud registration failed: $e');
          }
        }
        if (mounted) {
          widget.onCompleted(LoginSession(
            role: QalunaRole.kepala,
            tpqKode: p?['kode_tpq'] as String?,
            googleEmail: user?.email,
          ));
        }
      });

  @override
  Widget build(BuildContext context) => PopScope(
        // System back goes one step back instead of leaving the wizard.
        canPop: _step == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _ke(_step - 1);
        },
        child: Halaman(
          title: 'Daftarkan TPQ',
          controller: _scroll,
          onBack: () => _step == 0 ? Navigator.pop(context) : _ke(_step - 1),
          right: _step == 1 ? Tautan('Nanti saja', () => _ke(2), color: context.w.ink) : null,
          actions: switch (_step) {
            0 => [Btn('Lanjut', _langkah1, busy: _saving)],
            1 => [
                Btn('Simpan dan tambah lagi', _saving ? null : _simpanSantri, line: true),
                Btn('Lanjut', _langkah2, busy: _saving),
              ],
            _ => [Btn('Selesai', _pin.text.length < 4 ? null : _selesai, busy: _saving)],
          },
          children: [
            Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: i <= _step ? context.w.brand : context.w.line,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Tx.sub('Langkah ${_step + 1} dari 3'),
            const SizedBox(height: 4),
            Tx(
              switch (_step) {
                0 => 'Tentang TPQ-mu',
                1 => _tersimpan == 0 ? 'Santri pertama' : 'Santri ke-${_tersimpan + 1}',
                _ => 'Infaq bulanan',
              },
              size: 28,
              weight: w8,
            ),
            const SizedBox(height: 20),
            ...switch (_step) { 0 => _tentang(), 1 => _santriPertama(), _ => _uang() },
          ],
        ),
      );

  List<Widget> _tentang() => [
        Isian(
          'Nama TPQ',
          controller: _namaTpq,
          focusNode: _namaTpqFocus,
          error: _namaTpqError,
          capitalization: TextCapitalization.words,
          action: TextInputAction.next,
          onChanged: (_) {
            if (_namaTpqError != null) setState(() => _namaTpqError = null);
          },
        ),
        const SizedBox(height: 16),
        Isian('Nama kepala',
            controller: _namaKepala, capitalization: TextCapitalization.words, help: 'Tercetak di rapor dan piagam.'),
        const SizedBox(height: 16),
        const Tx('Buku yang dipakai', weight: w6),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in KurikulumMateri.metodeUtama)
              Pilihan(m == 'LAINNYA' ? 'Lainnya' : KurikulumMateri.labelMetode(m), m == _metode,
                  () => setState(() => _metode = m)),
          ],
        ),
      ];

  List<Widget> _santriPertama() => [
        Isian(
          'Nama santri',
          controller: _santri,
          focusNode: _santriFocus,
          error: _santriError,
          capitalization: TextCapitalization.words,
          action: TextInputAction.next,
          onChanged: (_) {
            if (_santriError != null) setState(() => _santriError = null);
          },
        ),
        const SizedBox(height: 16),
        Isian(
          'Nomor WA wali',
          controller: _wa,
          focusNode: _waFocus,
          error: _waError,
          keyboard: TextInputType.phone,
          right: Tautan('Kontak', () async {
            final c = await ambilKontak(context);
            if (c == null || !mounted) return;
            setState(() {
              _wa.text = c.phone;
              _namaKontak = c.name;
              _waError = null;
            });
          }),
          onChanged: (_) {
            if (_waError != null) setState(() => _waError = null);
          },
        ),
        const SizedBox(height: 16),
        const Tx('Sampai jilid berapa?', weight: w6),
        const SizedBox(height: 8),
        PilihJilid(
          value: _level,
          buku: _metode == 'LAINNYA' ? 'Iqro' : KurikulumMateri.labelMetode(_metode),
          onChanged: (v) => setState(() => _level = v),
        ),
      ];

  List<Widget> _uang() => [
        Isian(
          'Per santri, per bulan',
          controller: _infaq,
          keyboard: TextInputType.number,
          hint: 'Rp0',
          formatters: [
            TextInputFormatter.withFunction((lama, n) {
              final angka = n.text.replaceAll(RegExp('[^0-9]'), '');
              final v = angka.isEmpty || angka.length > 9 ? null : int.parse(angka);
              if (v == null) return angka.isEmpty ? TextEditingValue.empty : lama;
              final t = QrisService.formatRupiah(v);
              return TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
            }),
          ],
          help: 'Bisa dibedakan nanti untuk santri yatim atau bersubsidi. Kosongkan kalau tidak ada infaq.',
        ),
        const SizedBox(height: 24),
        const Tx('PIN keuangan', weight: w6),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: KotakKode(
            controller: _pin,
            label: 'PIN keuangan, 4 angka',
            rahasia: true,
            height: 56,
            width: 52,
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: 8),
        const Tx.sub('Dipakai membuka Infaq dan Kas saat HP dipinjam.'),
      ];
}
