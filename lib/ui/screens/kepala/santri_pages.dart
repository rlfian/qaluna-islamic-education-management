import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../services/auth_service.dart';
import '../../../services/berkas_santri.dart';
import '../../../services/contact_picker_service.dart';
import '../../../services/qris_service.dart';
import '../../../services/tpq_repository.dart';
import '../../../services/wa_service.dart';
import '../../widgets/qaluna_widgets.dart';
import 'kunci_keuangan.dart';

/// "0812 9876 5432", as people write it.
String tampilWa(String? raw) {
  final n = WaService.normalizeWaNumber(raw);
  if (n == null) return '';
  final d = '0${n.substring(2)}';
  return [
    d.substring(0, 4),
    for (var i = 4; i < d.length; i += 4) d.substring(i, i + 4 > d.length ? d.length : i + 4),
  ].join(' ');
}

/// Saves [santri] with only the given values changed.
Future<int> ubahSantri(TpqRepository repo, Map<String, Object?> santri, {String? pinRapor}) => repo.saveSantri(
      id: santri['id'] as int,
      nama: santri['nama'] as String,
      namaWali: santri['nama_wali'] as String,
      noWaWali: santri['no_wa_wali'] as String?,
      levelBacaan: santri['level_bacaan'] as String,
      statusInfaq: santri['status_infaq'] as String? ?? 'REGULER',
      nominalInfaqKhusus: santri['nominal_infaq_khusus'] as int?,
      pinRapor: pinRapor ?? santri['pin_rapor'] as String?,
    );

/// Student list import used by the empty home page and the santri form.
Future<bool> ambilDariBerkas(BuildContext context, TpqRepository repo) async {
  final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['xlsx', 'csv', 'txt']);
  if (files.isEmpty || files.first.path == null) return false;
  try {
    final out = await repo.importSantri(bacaBerkasSantri(await File(files.first.path!).readAsBytes()));
    if (!context.mounted) return out.imported > 0;
    if (out.imported + out.skippedDuplicates == 0) {
      await showActionMessage(context, 'Tidak ada nama santri di berkas itu. Baris pertama berisi judul: Nama, Wali, Nomor WA, Jilid.');
    } else {
      kabarkan(context, '${out.imported} santri masuk, ${out.skippedDuplicates} sudah ada sebelumnya');
    }
    return out.imported > 0;
  } catch (_) {
    if (context.mounted) {
      await showActionMessage(context, 'Berkas ini tidak terbaca. Pilih berkas Excel (.xlsx) atau CSV berisi daftar santri.');
    }
    return false;
  }
}

/// Picks a phone number from the contacts app, or explains why it could not.
Future<({String name, String phone})?> ambilKontak(BuildContext context) async {
  try {
    return await ContactPickerService.pickPhone();
  } catch (_) {
    if (context.mounted) await showActionMessage(context, 'Kontak tidak dapat dibuka. Ketik nomornya langsung.');
    return null;
  }
}

/// Everything the Kepala needs about one santri.
class DataSantriPage extends StatefulWidget {
  final TpqRepository repo;
  final int santriId;

  const DataSantriPage({super.key, required this.repo, required this.santriId});

  @override
  State<DataSantriPage> createState() => _DataSantriPageState();
}

class _DataSantriPageState extends State<DataSantriPage> {
  Map<String, Object?>? _s;
  Map<String, Object?>? _setoran;
  Map<String, Object?>? _tagihan;
  List<Map<String, Object?>> _saudara = [];
  int _nominalUmum = 0;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final semua = await widget.repo.listSantri();
    final s = semua.where((x) => x['id'] == widget.santriId).firstOrNull;
    if (s == null) {
      if (mounted) Navigator.pop(context);
      return;
    }
    final setoran = await widget.repo.latestSetoranBySantri();
    final tagihan = await widget.repo.listTagihan(periodeBulan: TpqRepository.currentMonthYm());
    final profil = await widget.repo.getProfile();
    if (!mounted) return;
    setState(() {
      _s = s;
      _setoran = setoran[widget.santriId];
      _tagihan = tagihan.where((t) => t['santri_id'] == widget.santriId).firstOrNull;
      _nominalUmum = profil?['nominal_infaq_default'] as int? ?? 0;
      final wa = s['no_wa_wali'] as String? ?? '';
      _saudara = wa.isEmpty ? [] : semua.where((x) => x['no_wa_wali'] == wa && x['id'] != s['id']).toList();
    });
  }

  Future<void> _ubah() async {
    await buka(context, FormSantriPage(repo: widget.repo, existing: _s));
    await _muat();
  }

  Future<void> _kirimWa() async {
    final s = _s!;
    final ok = await WaService.openWhatsAppChat(s['no_wa_wali'] as String?, "Assalamu'alaikum ${s['nama_wali']}, ");
    if (!ok && mounted) await showActionMessage(context, 'Nomor WA kosong atau WhatsApp tidak dapat dibuka.');
  }

  Future<void> _buatPin() async {
    final pin = await mintaPinBaru(context, 'PIN rapor', help: 'Wali memakai 4 angka ini untuk membuka rapor.');
    if (pin == null) return;
    await ubahSantri(widget.repo, _s!, pinRapor: pin);
    await _muat();
  }

  Future<void> _nonaktifkan() async {
    final yes = await tanyakan(
      context,
      'Nonaktifkan ${_s!['nama']}?',
      'Namanya tidak tampil lagi di daftar santri, absen, dan tagihan baru.',
      'Nonaktifkan',
    );
    if (!yes) return;
    await widget.repo.deactivateSantri(widget.santriId);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    if (s == null) return const Scaffold(body: SafeArea(child: KerangkaMuat('Mengambil data santri')));
    final jilid = Jilid.fromLevel(s['level_bacaan'] as String?);
    final wa = tampilWa(s['no_wa_wali'] as String?);
    final status = s['status_infaq'] as String;
    final bulan = namaBulan[DateTime.now().month - 1];
    final nominal = status == 'SUBSIDI' ? (s['nominal_infaq_khusus'] as int? ?? _nominalUmum) : _nominalUmum;
    final pin = s['pin_rapor'] as String? ?? '';
    final c = jilid.onColor;
    return Scaffold(
      body: Column(
        children: [
          CoverPanel(
            jilid: jilid,
            atas: true,
            minHeight: 196,
            padding: const EdgeInsets.fromLTRB(0, 0, 8, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IkonBtn(Ikon.back, 'Kembali', () => Navigator.pop(context), color: c),
                    const Spacer(),
                    Tautan('Ubah', _ubah, color: c),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 14, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Tx(s['nama'] as String, size: 28, weight: w8),
                            const SizedBox(height: 28),
                            Tx('${levelRapi(s['level_bacaan'])}${posisi(_setoran, awalan: ', ')}'),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      TandaJilid(jilid),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                RuledRow(
                  title: s['nama_wali'] as String,
                  subtitle: [
                    wa.isEmpty ? 'Nomor WA belum diisi' : wa,
                    if (_saudara.isNotEmpty) 'saudara ${_saudara.map((x) => x['nama']).join(' dan ')}',
                  ].join(', '),
                  trailing: Tautan(wa.isEmpty ? 'Isi' : 'Kirim WA', wa.isEmpty ? _ubah : _kirimWa, rapat: true),
                ),
                if (_setoran != null)
                  RuledRow(
                    title: 'Disimak ${_setoran!['pencatat_nama']}',
                    subtitle: '${hariRelatif(_setoran!['tanggal_waktu'])}, '
                        '${sentenceCase(_setoran!['nilai_kelancaran']).toLowerCase()}, tajwid ${_setoran!['nilai_tajwid']}',
                  )
                else
                  const RuledRow(title: 'Belum pernah setoran', subtitle: 'Muncul setelah ustadz menyimak'),
                RuledRow(
                  title: status == 'BEBAS_INFAQ' ? 'Bebas infaq' : 'Infaq ${QrisService.formatRupiah(nominal)}',
                  subtitle: status == 'BEBAS_INFAQ'
                      ? 'Tidak ditagih setiap bulan'
                      : '${status == 'SUBSIDI' ? 'Bersubsidi' : 'Tarif biasa'}, $bulan ${_tagihan == null ? 'belum ditagih' : _tagihan!['status_pembayaran'] == 'LUNAS' ? 'sudah lunas' : 'belum dibayar'}',
                ),
                RuledRow(
                  title: 'PIN rapor',
                  subtitle: pin.isEmpty ? 'Belum dibuat' : pin,
                  trailing: Tautan(pin.isEmpty ? 'Buat' : 'Ganti', _buatPin, rapat: true),
                ),
                const SizedBox(height: 16),
                Center(child: Tautan('Nonaktifkan santri', _nonaktifkan, color: context.w.danger)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class FormSantriPage extends StatefulWidget {
  final TpqRepository repo;
  final Map<String, Object?>? existing;

  const FormSantriPage({super.key, required this.repo, this.existing});

  @override
  State<FormSantriPage> createState() => _FormSantriPageState();
}

class _FormSantriPageState extends State<FormSantriPage> {
  late final _lama = widget.existing;
  late final _nama = TextEditingController(text: _lama?['nama'] as String? ?? '');
  late final _wali = TextEditingController(text: _lama?['nama_wali'] as String? ?? '');
  late final _wa = TextEditingController(text: _lama?['no_wa_wali'] as String? ?? '');
  late final _khusus = TextEditingController(text: (_lama?['nominal_infaq_khusus'] as int?)?.toString() ?? '');
  late String _level = _lama?['level_bacaan'] as String? ?? 'Iqro Jilid 1';
  late String _status = _lama?['status_infaq'] as String? ?? 'REGULER';
  bool _tagih = true;
  String? _namaError, _waError;
  final _guard = TapGuard();

  @override
  void dispose() {
    for (final c in [_nama, _wali, _wa, _khusus]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _kontak() async {
    final c = await ambilKontak(context);
    if (c == null || !mounted) return;
    setState(() {
      if (_wali.text.trim().isEmpty) _wali.text = c.name;
      _wa.text = c.phone;
      _waError = null;
    });
  }

  Future<void> _simpan() => _guard.run(() async {
        setState(() {
          _namaError = _nama.text.trim().isEmpty ? 'Isi nama santri dulu.' : null;
          _waError = waNumberProblem(_wa.text);
        });
        if (_namaError != null || _waError != null) return;
        final id = await widget.repo.saveSantri(
          id: _lama?['id'] as int?,
          nama: _nama.text,
          namaWali: _wali.text.trim().isEmpty ? 'Wali santri' : _wali.text,
          noWaWali: _wa.text,
          levelBacaan: _level,
          statusInfaq: _status,
          nominalInfaqKhusus: int.tryParse(_khusus.text),
          pinRapor: _lama?['pin_rapor'] as String?,
        );
        if (_lama == null && _tagih && _status != 'BEBAS_INFAQ') {
          await widget.repo.generateBayarDiMuka(id, [TpqRepository.currentMonthYm()]);
        }
        if (mounted) Navigator.pop(context, true);
      });

  @override
  Widget build(BuildContext context) => Halaman(
        title: _lama == null ? 'Tambah santri' : 'Ubah data santri',
        right: _lama != null
            ? null
            : Tautan('Dari berkas', () async {
                if (await ambilDariBerkas(context, widget.repo) && context.mounted) Navigator.pop(context, true);
              }, color: context.w.ink),
        actions: [Btn('Simpan', _simpan)],
        children: [
          Isian('Nama santri',
              controller: _nama, error: _namaError, capitalization: TextCapitalization.words, action: TextInputAction.next),
          const SizedBox(height: 16),
          Isian('Nama wali',
              controller: _wali, capitalization: TextCapitalization.words, action: TextInputAction.next, hint: 'Bapak Hendra'),
          const SizedBox(height: 16),
          Isian('Nomor WA wali',
              controller: _wa,
              error: _waError,
              keyboard: TextInputType.phone,
              right: Tautan('Kontak', _kontak),
              help: 'Kakak dan adik memakai nomor yang sama supaya tagihannya digabung.'),
          const SizedBox(height: 16),
          const Tx('Sampai jilid berapa?', weight: w6),
          const SizedBox(height: 8),
          PilihJilid(value: _level, onChanged: (v) => setState(() => _level = v)),
          const SizedBox(height: 24),
          const Tx('Infaq bulanan', weight: w6),
          const SizedBox(height: 8),
          PilihanBaris(
            const [('REGULER', 'Biasa'), ('SUBSIDI', 'Subsidi'), ('BEBAS_INFAQ', 'Bebas')],
            _status,
            (v) => setState(() => _status = v),
          ),
          if (_status == 'SUBSIDI') ...[
            const SizedBox(height: 16),
            Isian('Nominal bersubsidi',
                controller: _khusus,
                keyboard: TextInputType.number,
                formatters: [FilteringTextInputFormatter.digitsOnly],
                help: 'Per bulan, tulis angkanya saja.'),
          ],
          if (_lama == null && _status != 'BEBAS_INFAQ') ...[
            const SizedBox(height: 16),
            SakelarBaris('Tagih bulan ini', _tagih, (v) => setState(() => _tagih = v),
                subtitle: 'Matikan kalau baru masuk di akhir bulan'),
          ],
        ],
      );
}

class FormUstadzPage extends StatefulWidget {
  final TpqRepository repo;
  final Map<String, Object?>? existing;

  const FormUstadzPage({super.key, required this.repo, this.existing});

  @override
  State<FormUstadzPage> createState() => _FormUstadzPageState();
}

class _FormUstadzPageState extends State<FormUstadzPage> {
  late final _lama = widget.existing;
  late final _nama = TextEditingController(text: _lama?['nama'] as String? ?? '');
  late final _wa = TextEditingController(text: _lama?['no_wa'] as String? ?? '');
  late final _spes = TextEditingController(text: _lama?['spesialisasi'] as String? ?? '');
  final _pin = TextEditingController();
  String? _namaError, _waError, _pinError;
  final _guard = TapGuard();

  @override
  void dispose() {
    for (final c in [_nama, _wa, _spes, _pin]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() => _guard.run(() async {
        final pin = _pin.text.trim();
        setState(() {
          _namaError = _nama.text.trim().isEmpty ? 'Isi nama ustadz dulu.' : null;
          _waError = waNumberProblem(_wa.text);
          _pinError = pin.isEmpty || RegExp(r'^\d{4,6}$').hasMatch(pin) ? null : 'PIN harus 4 sampai 6 angka.';
        });
        if (_namaError != null || _waError != null || _pinError != null) return;
        final id = await widget.repo.saveUstadz(
          id: _lama?['id'] as int?,
          nama: _nama.text,
          noWa: _wa.text,
          spesialisasi: _spes.text,
        );
        if (pin.isNotEmpty) {
          final saved = (await widget.repo.listUstadz(activeOnly: false)).where((u) => u['id'] == id).firstOrNull;
          if (saved != null) await AuthService.setUstadzPin(saved['uuid'] as String, pin);
        }
        if (mounted) Navigator.pop(context, true);
      });

  @override
  Widget build(BuildContext context) => Halaman(
        title: _lama == null ? 'Tambah ustadz' : 'Ubah data ustadz',
        actions: [Btn('Simpan', _simpan)],
        children: [
          Isian('Nama ustadz atau ustadzah',
              controller: _nama, error: _namaError, capitalization: TextCapitalization.words, action: TextInputAction.next),
          const SizedBox(height: 16),
          Isian('Nomor WhatsApp',
              controller: _wa,
              error: _waError,
              keyboard: TextInputType.phone,
              right: Tautan('Kontak', () async {
                final c = await ambilKontak(context);
                if (c == null || !mounted) return;
                setState(() {
                  if (_nama.text.trim().isEmpty) _nama.text = c.name;
                  _wa.text = c.phone;
                });
              }),
              help: 'Dipakai ustadz untuk bergabung dengan kode TPQ.'),
          const SizedBox(height: 16),
          Isian('Mengajar apa', controller: _spes, hint: 'Iqro, Tahfidz', capitalization: TextCapitalization.sentences),
          const SizedBox(height: 16),
          Isian('PIN masuk',
              controller: _pin,
              error: _pinError,
              obscure: true,
              keyboard: TextInputType.number,
              formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              help: 'Boleh kosong. Hanya perlu kalau HP ini dipakai bersama.'),
        ],
      );
}
