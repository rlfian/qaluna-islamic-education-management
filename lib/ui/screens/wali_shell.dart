import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/mushaf.dart';
import '../../data/surah_arab.dart';
import '../../data/surah_lookup.dart';
import '../../services/keluarga_infaq.dart';
import '../../services/murajaah_service.dart';
import '../../services/qris_service.dart';
import '../../services/report_pdf_service.dart';
import '../../services/tpq_repository.dart';
import '../widgets/qaluna_widgets.dart';
import 'kepala/lainnya_pages.dart' show KotakQr;
import 'kepala/uang_pages.dart' show bulanIndo, gabungNama;

class WaliShell extends StatefulWidget {
  final TpqRepository repo;
  final VoidCallback onSwitchRole;
  final int? verifiedSantriId;

  const WaliShell({super.key, required this.repo, required this.onSwitchRole, this.verifiedSantriId});

  @override
  State<WaliShell> createState() => _WaliShellState();
}

class _WaliShellState extends State<WaliShell> {
  int _tab = 0;
  bool _loading = true;
  /// The child this parent proved to know; null until then.
  late int? _idAnak = widget.verifiedSantriId;
  /// Null until the parent chooses: then all surah show once one outside Juz 30 was recited.
  bool? _pilihSemua;
  bool get _semuaSurat => _pilihSemua ?? _progresList.any((x) => (x['nomor_surat'] as int) < 78);
  Map<String, Object?>? _profile;
  List<Map<String, Object?>> _santriList = [];
  Map<String, Object?>? _anak;
  List<Map<String, Object?>> _setoranList = [];
  List<Map<String, Object?>> _progresList = [];
  List<Map<String, Object?>> _tagihan = [];
  Map<String, String> _presensi = {};
  final _gateCtrl = TextEditingController();
  bool _gateSalah = false;
  final _guard = TapGuard();

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _gateCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final profile = await widget.repo.getProfile();
      final semua = await widget.repo.listSantri(activeOnly: true);
      var santri = semua;
      final utama = semua.where((s) => s['id'] == _idAnak).firstOrNull;
      if (utama != null) {
        final wa = utama['no_wa_wali'] as String? ?? '';
        santri = wa.isEmpty ? [utama] : semua.where((s) => s['no_wa_wali'] == wa).toList();
      }
      final anak = santri.where((s) => s['id'] == (_anak?['id'] ?? _idAnak)).firstOrNull ??
          santri.firstOrNull;
      var setoran = <Map<String, Object?>>[];
      var progres = <Map<String, Object?>>[];
      var tagihan = <Map<String, Object?>>[];
      var presensi = <String, String>{};
      if (anak != null) {
        final id = anak['id'] as int;
        setoran = await widget.repo.listSetoran(santriId: id, statusVerifikasi: 'VERIFIED', limit: 1000);
        progres = await widget.repo.listProgresSurat(id);
        presensi = await widget.repo.getPresensiSantri(id, '0000-00-00', '9999-12-31');
        final ids = {for (final s in santri) s['id']};
        tagihan = (await widget.repo.listTagihan()).where((t) => ids.contains(t['santri_id'])).toList();
      }
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _santriList = santri;
        _anak = anak;
        _setoranList = setoran;
        _progresList = progres;
        _tagihan = tagihan;
        _presensi = presensi;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pilihAnak(Map<String, Object?> anak) async {
    if (anak['id'] == _anak?['id']) return;
    setState(() => _anak = anak);
    await _refresh();
  }

  String get _panggilan => (_anak!['nama'] as String).split(' ').first;
  String get _namaTpq => _profile?['nama_tpq'] as String? ?? 'TPQ';
  Widget get _akun =>
      AccountMenu(nama: _anak?['nama_wali'] as String?, onRefresh: _refresh, onLogout: widget.onSwitchRole);

  @override
  Widget build(BuildContext context) {
    if (!_loading && _anak != null && _idAnak == null) return _pintu();
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _tab = 0);
      },
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _loading
              ? const [BilahJudul('Rapor anak'), Expanded(child: KerangkaMuat('Mengambil data anak'))]
              : _anak == null
                  ? [
                      BilahBeranda(title: _namaTpq, subtitle: tanggalIndo(DateTime.now()), right: _akun),
                      _isi(const [
                        Kosong('Belum ada data anak', 'Kepala TPQ perlu mendaftarkan anakmu dengan nomor WA yang kamu pakai.'),
                      ]),
                    ]
                  : switch (_tab) {
                      0 => _hariIni(),
                      1 => _hafalan(),
                      2 => _rapor(),
                      _ => _infaq(),
                    },
        ),
        bottomNavigationBar: QalunaNavBar(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          items: const [
            (icon: Ikon.home, label: 'Hari ini', badge: 0),
            (icon: Ikon.book, label: 'Hafalan', badge: 0),
            (icon: Ikon.ledger, label: 'Rapor', badge: 0),
            (icon: Ikon.card, label: 'Infaq', badge: 0),
          ],
        ),
      ),
    );
  }

  Widget _isi(List<Widget> children, {EdgeInsets padding = const EdgeInsets.fromLTRB(20, 0, 20, 24)}) => Expanded(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(padding: padding, children: children),
        ),
      );

  // ==================== PINTU RAPOR ====================
  static String _kodeRapor(Map<String, Object?> s) {
    final wa = s['no_wa_wali'] as String? ?? '', pin = s['pin_rapor'] as String? ?? '';
    return pin.isNotEmpty ? pin : (wa.length >= 4 ? wa.substring(wa.length - 4) : '');
  }

  /// Opens only the family whose code was typed. Two families with the same
  /// code stay closed: the child has to be picked on the sign-in page then.
  Future<void> _bukaRapor(bool bebas) async {
    final cocok = bebas ? _santriList : _santriList.where((s) => _kodeRapor(s) == _gateCtrl.text).toList();
    if (cocok.isEmpty || {for (final s in cocok) s['no_wa_wali']}.length > 1) {
      _gateCtrl.clear();
      setState(() => _gateSalah = true);
      return;
    }
    setState(() {
      _idAnak = cocok.first['id'] as int;
      _anak = null;
      _loading = true;
    });
    await _refresh();
  }

  Widget _pintu() {
    final kunci = {for (final s in _santriList) _kodeRapor(s)}..remove('');
    final pakaiPin = _santriList.every((s) => (s['pin_rapor'] as String? ?? '').isNotEmpty);
    // Without any number on record only a phone that holds a single child opens freely.
    final bebas = kunci.isEmpty && _santriList.length == 1;
    return Halaman(
      title: 'Rapor anak',
      onBack: widget.onSwitchRole,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      actions: [
        Btn(
          'Buka rapor',
          !bebas && _gateCtrl.text.length < 4 ? null : () => _bukaRapor(bebas),
        ),
      ],
      children: [
        Tx(pakaiPin ? 'PIN rapormu berapa?' : 'Nomor WA-mu berakhiran apa?', size: 28, weight: w8),
        const SizedBox(height: 8),
        Tx.sub(bebas
            ? 'Nomor wali belum dicatat TPQ, jadi rapor ${_anak!['nama']} bisa langsung dibuka.'
            : pakaiPin
                ? 'Ketik 4 angka PIN rapor dari TPQ. Cukup sekali di HP ini.'
                : 'Ketik 4 angka terakhir nomor yang terdaftar di TPQ. Cukup sekali di HP ini.'),
        if (!bebas) ...[
          const SizedBox(height: 24),
          KotakKode(
            controller: _gateCtrl,
            label: '4 angka',
            autofocus: true,
            error: _gateSalah,
            onChanged: (_) => setState(() => _gateSalah = false),
          ),
          if (_gateSalah) ...[
            const SizedBox(height: 8),
            Tx('Angkanya belum cocok. Coba lagi, atau tanya Kepala TPQ.', weight: w6, color: context.w.danger),
          ],
        ],
      ],
    );
  }

  // ==================== HARI INI ====================
  List<Widget> _hariIni() {
    final s = _anak!;
    final latest = _setoranList.firstOrNull;
    final catatan = (latest?['catatan_ustadz'] as String? ?? '').trim();
    return [
      _isi(padding: const EdgeInsets.only(bottom: 24), [
        _sampul(s, latest),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (catatan.isNotEmpty) ...[Tx('"$catatan"'), const SizedBox(height: 20)],
              const JudulBagian('Minggu ini'),
              const SizedBox(height: 8),
              _mingguan(),
            ],
          ),
        ),
      ]),
    ];
  }

  Widget _sampul(Map<String, Object?> s, Map<String, Object?>? latest) {
    final level = (s['level_bacaan'] as String? ?? '').trim();
    final jilid = Jilid.fromLevel(level);
    final c = jilid.onColor;
    final penyimak = (latest?['pencatat_nama'] as String? ?? '').trim();
    final waktu = DateTime.tryParse(latest?['tanggal_waktu'] as String? ?? '');
    final jam = waktu == null ? '' : '${'${waktu.hour}'.padLeft(2, '0')}.${'${waktu.minute}'.padLeft(2, '0')}';
    final kapan = waktu == null
        ? ''
        : TpqRepository.todayYmd(waktu) == TpqRepository.todayYmd()
            ? 'pukul $jam'
            : hariRelatif(latest!['tanggal_waktu']).toLowerCase();

    return CoverPanel(
      jilid: jilid,
      atas: true,
      minHeight: 364,
      padding: const EdgeInsets.fromLTRB(12, 4, 8, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final a in _santriList) _tabAnak(a, a['id'] == s['id'], jilid)],
                ),
              ),
              _akun,
            ],
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (level.contains(RegExp(r'\d')))
                        Tx(levelRapi(level.replaceFirst(RegExp(r'\s*\d.*'), '')), weight: w6, color: c),
                      SizedBox(
                        height: 124,
                        child: FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: Tx(jilid.key == 'lain' && level.isNotEmpty ? level : jilid.mark,
                              size: 120, weight: w8, color: jilid.accent),
                        ),
                      ),
                    ],
                  ),
                ),
                if (latest != null) ...[const SizedBox(width: 12), _halaman(latest)],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Tx(latest == null ? 'Belum ada setoran' : sentenceCase(latest['nilai_kelancaran']),
                    size: 28, weight: w8, color: c),
                const SizedBox(height: 4),
                Tx(
                  latest == null
                      ? 'Muncul di sini setelah ustadz menyimak.'
                      : 'Tajwid ${latest['nilai_tajwid']}, disimak ${penyimak.isEmpty ? '' : '$penyimak '}$kapan',
                  color: c,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabAnak(Map<String, Object?> anak, bool aktif, Jilid jilid) {
    final c = jilid.onColor;
    return Semantics(
      button: true,
      selected: aktif,
      label: anak['nama'] as String,
      excludeSemantics: true,
      child: Material(
        color: aktif ? context.w.paper : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: aktif ? BorderSide.none : BorderSide(color: c),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _pilihAnak(anak),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Tx((anak['nama'] as String).split(' ').first, weight: w7, color: aktif ? context.w.ink : c),
            ),
          ),
        ),
      ),
    );
  }

  /// The page the child reached, drawn as a sheet of paper.
  Widget _halaman(Map<String, Object?> latest) {
    final Warna(:ink, :sub, :paper) = context.w;
    final metode = latest['metode_bacaan'] as String;
    final ayat = KurikulumMateri.perAyat(latest);
    final mushaf = KurikulumMateri.perHalamanMushaf(latest);
    final lepas = KurikulumMateri.isMateriLepas(metode);
    final selesai = latest['ayat_selesai'] as int?;
    final ulang = latest['nilai_kelancaran'] == 'ULANG';
    final max = mushaf ? Mushaf.jumlahHalaman : ayat ? SurahLookup.byNomor(latest['nomor_surat'] as int? ?? 0)?.jumlahAyat : null;
    final besok = selesai == null || lepas
        ? ''
        : ulang
            ? 'besok diulang'
            : max != null && selesai >= max
                ? (mushaf ? 'khatam 30 juz' : 'surat selesai')
                : 'besok ${selesai + 1}';
    return Container(
      width: 142,
      constraints: const BoxConstraints(minHeight: 172),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(4)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Tx(lepas ? 'Materi' : ayat ? '${latest['surat_atau_jilid']}, ayat' : mushaf && selesai != null ? 'Juz ${Mushaf.juzHalaman(selesai)}, halaman' : 'Halaman',
              size: 14, color: sub, align: TextAlign.center),
          SizedBox(
            height: 84,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: lepas || selesai == null
                  ? SizedBox(
                      width: 126,
                      child: Tx(latest['surat_atau_jilid'] as String, size: 20, weight: w8, color: ink, align: TextAlign.center))
                  : Tx('$selesai', size: 72, weight: w8, color: ink),
            ),
          ),
          if (besok.isNotEmpty) Tx(besok, weight: w6, color: ink, align: TextAlign.center),
        ],
      ),
    );
  }

  /// Class days of this week. A setoran also proves the child came; an empty
  /// box only means nothing was recorded.
  Widget _mingguan() {
    final setoran = {for (final x in _setoranList) (x['tanggal_waktu'] as String).substring(0, 10)};
    final now = DateTime.now();
    final minggu = [
      for (var i = 1; i <= 7; i++) TpqRepository.todayYmd(DateTime(now.year, now.month, now.day - now.weekday + i)),
    ];
    String? status(String tgl) => _presensi[tgl] ?? (setoran.contains(tgl) ? 'HADIR' : null);
    // Weekend boxes appear only when something happened there.
    final n = status(minggu[6]) != null ? 7 : (status(minggu[5]) != null ? 6 : 5);
    return Row(
      children: [
        for (var i = 0; i < n; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(child: _hari(namaHari[i], status(minggu[i]))),
        ],
      ],
    );
  }

  Widget _hari(String hari, String? status) {
    final w = context.w;
    final hadir = status == 'HADIR';
    return Semantics(
      label: '$hari: ${status == null ? 'belum ada catatan' : sentenceCase(status)}',
      excludeSemantics: true,
      child: Container(
        height: math.max(64, MediaQuery.textScalerOf(context).scale(44) + 12),
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
        decoration: BoxDecoration(
          color: hadir ? w.wash : null,
          border: hadir ? null : Border.all(color: w.line),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              child: Tx(hariPendek(hari),
                  size: 14, weight: hadir ? w7 : FontWeight.w400, color: hadir ? w.ink : w.sub),
            ),
            if (hadir)
              QIcon(Ikon.check, size: 20, color: w.brand, stroke: 2.4)
            else
              SizedBox(
                height: 20,
                child: FittedBox(fit: BoxFit.scaleDown, child: Tx(sentenceCase(status), size: 14, weight: w6, color: w.danger)),
              ),
          ],
        ),
      ),
    );
  }

  // ==================== HAFALAN ====================
  List<Widget> _hafalan() {
    final byNomor = {for (final x in _progresList) x['nomor_surat'] as int: x};
    final asal = _semuaSurat ? SurahLookup.all : SurahLookup.juz30;
    int urut(SurahMeta s) => switch (byNomor[s.nomor]?['status_hafalan']) { 'LULUS_TASMI' => 0, 'PROSES' => 1, _ => 2 };
    // Children start from An-Nas, so the list runs backwards.
    final daftar = [...asal]..sort((a, b) {
        final u = urut(a).compareTo(urut(b));
        return u != 0 ? u : b.nomor.compareTo(a.nomor);
      });
    final lulus = asal.where((s) => urut(s) == 0).length;
    final w = context.w;
    final jq = Jilid.quran.color;
    return [
      BilahJudul('Hafalan $_panggilan', actions: [Tautan('Piagam', _piagam)]),
      _isi([
        Tx.sub(_semuaSurat ? "$lulus dari 114 surat Al-Qur'an sudah lulus." : '$lulus dari ${asal.length} surat Juz 30 sudah lulus.'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            for (final (label, fill, garis, tebal) in [
              ('Lulus', jq, null, 0.0),
              ('Sedang', null, w.ink, 3.0),
              ('Belum', null, w.ctl, 1.0),
            ])
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: fill,
                      border: garis == null ? null : Border.all(color: garis, width: tebal),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Tx(label, size: 14),
                ],
              ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            mainAxisExtent: 30 + MediaQuery.textScalerOf(context).scale(58),
          ),
          itemCount: daftar.length,
          itemBuilder: (_, i) => _surat(daftar[i], byNomor[daftar[i].nomor]),
        ),
        const SizedBox(height: 12),
        Center(
          child: Tautan(_semuaSurat ? 'Tampilkan Juz 30 saja' : 'Tampilkan semua 114 surat',
              () => setState(() => _pilihSemua = !_semuaSurat)),
        ),
      ]),
    ];
  }

  Widget _surat(SurahMeta s, Map<String, Object?>? row) {
    final w = context.w;
    final status = row?['status_hafalan'];
    final lulus = status == 'LULUS_TASMI', sedang = status == 'PROSES';
    return Semantics(
      button: true,
      label: '${s.nama}, ${lulus ? 'lulus' : sedang ? 'sedang dihafal' : 'belum'}',
      excludeSemantics: true,
      child: Material(
        color: lulus ? Jilid.quran.color : w.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: lulus
              ? (w.isDark ? BorderSide(color: w.ctl) : BorderSide.none)
              : BorderSide(color: sedang ? w.ink : w.ctl, width: sedang ? 3 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _detailSurat(s, row),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Arab(namaSuratArab(s.nomor), color: lulus ? Jilid.quran.accent : w.ink),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Tx(s.nama,
                      size: 14,
                      weight: sedang ? w7 : FontWeight.w400,
                      color: lulus
                          ? Colors.white
                          : sedang
                              ? w.ink
                              : w.sub),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _detailSurat(SurahMeta s, Map<String, Object?>? row) {
    final status = row?['status_hafalan'] as String? ?? 'BELUM';
    final jadwal = row?['jadwal_murajaah_berikutnya'] as String?;
    final due = MurajaahService.isMurajaahDue(statusHafalan: status, jadwalMurajaahBerikutnya: jadwal);
    String tgl(Object? x) {
      final d = DateTime.tryParse(x as String? ?? '');
      return d == null ? '-' : '${d.day} ${namaBulan[d.month - 1]} ${d.year}';
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Tx(s.nama, size: 28, weight: w8)),
                  Arab(namaSuratArab(s.nomor), size: 28),
                ],
              ),
              RuledRow(
                title: status == 'LULUS_TASMI'
                    ? 'Sudah hafal ${s.jumlahAyat} ayat'
                    : row == null
                        ? 'Belum disetor'
                        : 'Baru ${row['ayat_tercapai']} dari ${s.jumlahAyat} ayat',
                subtitle: 'Surat ke-${s.nomor}, juz ${s.juzAwal}',
              ),
              if (status == 'LULUS_TASMI') ...[
                RuledRow(title: 'Lulus', subtitle: tgl(row?['tanggal_lulus'])),
                RuledRow(title: due ? 'Waktunya diulang' : 'Diulang lagi', subtitle: tgl(jadwal), urgent: due),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _bagikanPdf(Uint8List bytes, String nama, String teks) async {
    final file = File(p.join((await getTemporaryDirectory()).path, nama));
    await file.writeAsBytes(bytes);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], text: teks));
  }

  Future<void> _piagam() => _guard.run(() async {
        final s = _anak!;
        final bytes = await ReportPdfService.buildPiagamKhatamPdf(
          namaTpq: _namaTpq,
          namaKepalaTpq: _profile?['nama_kepala_tpq'] as String?,
          ttdImagePath: _profile?['ttd_image_path'] as String?,
          namaSantri: s['nama'] as String,
          predikat: 'Mumtaz (${s['nilai_tajwid_terakhir']})',
          tanggalLulus: TpqRepository.todayYmd(),
          capaianKhatam: s['level_bacaan'] as String,
        );
        await _bagikanPdf(bytes, 'Piagam_${s['nama']}.pdf', 'Piagam ${s['nama']}');
      });

  // ==================== RAPOR ====================
  List<Widget> _rapor() {
    final s = _anak!;
    final jilid = Jilid.fromLevel(s['level_bacaan'] as String?);
    final url = ReportPdfService.buildRaporWebUrl(
      appsScriptBaseUrl: _profile?['rapor_apps_script_url'] as String?,
      kodeAksesRapor: s['kode_akses_rapor'] as String,
    );
    // A recorded setoran also counts as a day present.
    final hari = {
      for (final x in _setoranList) (x['tanggal_waktu'] as String).substring(0, 10): 'HADIR',
      for (final e in _presensi.entries) if (e.value != 'LIBUR') e.key: e.value,
    };
    final hadir = hari.values.where((v) => v == 'HADIR').length;
    final lancar = _setoranList.where((x) => x['nilai_kelancaran'] == 'LANCAR').length;
    final doa = {for (final x in _setoranList) if (x['metode_bacaan'] == 'DOA_HARIAN') x['surat_atau_jilid']}.length;
    final lulus = _progresList.where((x) => x['status_hafalan'] == 'LULUS_TASMI').length;
    final mushaf = _setoranList.where((x) => KurikulumMateri.perHalamanMushaf(x) && x['ayat_selesai'] != null).firstOrNull;
    final (sejak, sebelumnya) = _perjalanan(jilid);
    return [
      BilahJudul('Rapor $_panggilan', actions: [
        if (url != null)
          Tautan('Salin tautan', () async {
            await Clipboard.setData(ClipboardData(text: url));
            if (mounted) kabarkan(context, 'Tautan rapor disalin');
          }),
      ]),
      _isi(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), [
        Row(
          children: [
            BookCover(jilid,
                width: 72,
                caption: jilid.key.startsWith('j')
                    ? levelRapi((s['level_bacaan'] as String).replaceFirst(RegExp(r'\s*[Jj]ilid.*'), ''))
                    : null),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Tx(sejak ?? 'Sekarang di ${levelRapi(s['level_bacaan'])}', size: 20, weight: w7),
                  if (sebelumnya != null) ...[const SizedBox(height: 4), Tx.sub(sebelumnya)],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _baris('Hadir', hari.isEmpty ? '-' : '$hadir dari ${hari.length} hari'),
        _baris('Kelancaran', _setoranList.isEmpty ? '-' : 'Lancar $lancar kali'),
        _baris('Tajwid', _setoranList.isEmpty ? '-' : s['nilai_tajwid_terakhir'] as String),
        if (mushaf != null) _baris("Al-Qur'an", 'Halaman ${mushaf['ayat_selesai']} dari ${Mushaf.jumlahHalaman}'),
        if (lulus > 0) _baris('Surat hafal', '$lulus surat'),
        _baris('Doa harian', '$doa dari ${KurikulumMateri.daftarDoaHarian.length}'),
        const SizedBox(height: 20),
        const JudulBagian('Setoran terakhir'),
        if (_setoranList.isEmpty) const Tx.sub('Belum ada setoran.'),
        for (final r in _setoranList.take(10)) _barisSetoran(r),
      ]),
      AksiBawah(safeArea: false, children: [Btn('Kirim rapor PDF', () => _guard.run(() => _raporPdf(lulus)))]),
    ];
  }

  Widget _baris(String a, String b) => Container(
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.w.line))),
        child: Row(children: [Expanded(child: Tx(a)), const SizedBox(width: 12), Tx(b, weight: w7)]),
      );

  Widget _barisSetoran(Map<String, Object?> r) => Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.w.line))),
        child: Row(
          children: [
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(76),
              child: Tx.sub(_tanggalPendek(r['tanggal_waktu'] as String), size: 14),
            ),
            Expanded(child: Tx(isiSetoran(r))),
            const SizedBox(width: 8),
            Tx(sentenceCase(r['nilai_kelancaran']), weight: w6),
          ],
        ),
      );

  String _tanggalPendek(String iso) {
    final h = hariRelatif(iso);
    final d = DateTime.parse(iso);
    return h.startsWith('${d.day} ') ? '${d.day} ${namaBulan[d.month - 1].substring(0, 3)}' : h;
  }

  /// Since when the child reads this jilid and how long the previous one took,
  /// told only when the recorded setoran show it.
  (String?, String?) _perjalanan(Jilid kini) {
    final urut = _setoranList.reversed.toList();
    DateTime? awal(String key) =>
        DateTime.tryParse(urut.where((r) => _kunci(r) == key).firstOrNull?['tanggal_waktu'] as String? ?? '');
    final mulai = awal(kini.key);
    if (mulai == null || kini.key == 'lain') return (null, null);
    final sejak = 'Di ${kini.key == 'quran' ? kini.label : kini.label.toLowerCase()} sejak ${mulai.day} ${namaBulan[mulai.month - 1]}';
    final i = Jilid.all.indexWhere((j) => j.key == kini.key);
    final lalu = i > 0 ? awal(Jilid.all[i - 1].key) : null;
    if (lalu == null || !lalu.isBefore(mulai)) return (sejak, null);
    final h = mulai.difference(lalu).inDays;
    return (sejak, '${Jilid.all[i - 1].label} selesai dalam ${h < 14 ? '${math.max(h, 1)} hari' : '${(h / 7).round()} minggu'}.');
  }

  String _kunci(Map<String, Object?> r) => KurikulumMateri.isQuranAyatBased(r['metode_bacaan'] as String)
      ? 'quran'
      : Jilid.fromLevel(r['surat_atau_jilid'] as String?).key;

  Future<void> _raporPdf(int lulus) async {
    final s = _anak!;
    final bytes = await ReportPdfService.buildRaporSantriPdf(
      namaTpq: _namaTpq,
      namaKepalaTpq: _profile?['nama_kepala_tpq'] as String?,
      ttdImagePath: _profile?['ttd_image_path'] as String?,
      namaSantri: s['nama'] as String,
      namaWali: s['nama_wali'] as String,
      levelBacaan: s['level_bacaan'] as String,
      nilaiTajwid: s['nilai_tajwid_terakhir'] as String,
      catatanRapor: s['catatan_rapor'] as String?,
      recentSetoran: _setoranList,
      totalLulusTasmi: lulus,
    );
    await _bagikanPdf(bytes, 'Rapor_${s['nama']}.pdf', 'Rapor QALUNA ${s['nama']}');
  }

  // ==================== INFAQ ====================
  List<Widget> _infaq() {
    final s = _anak!;
    final ini = TpqRepository.currentMonthYm();
    final k = KeluargaInfaq(s['nama_wali'] as String, s['no_wa_wali'] as String?, _tagihan);
    final tunggak = k.bulanBelumLunas;
    final bayar = tunggak.firstOrNull;
    final buka = bayar == null ? <Map<String, Object?>>[] : k.terbuka(bayar);
    final nominal = KeluargaInfaq.total(buka);
    final kode = KeluargaInfaq.kode(buka);
    return [
      BilahJudul('Kartu infaq', actions: [_akun, const SizedBox(width: 8)]),
      _isi([
        Tx.sub('Keluarga ${s['nama_wali']}, ${_santriList.length} anak'),
        const SizedBox(height: 12),
        _kartu(k, ini),
        const SizedBox(height: 20),
        if (bayar == null)
          Tx(_tagihan.isEmpty ? 'Belum ada tagihan dari TPQ.' : 'Semua tagihan sudah lunas. Terima kasih.',
              size: 20, weight: w7)
        else ...[
          _bayar(bayar, nominal, kode, buka),
          if (tunggak.length > 1) ...[
            const SizedBox(height: 12),
            Tx('Sesudah ini masih ada ${gabungNama([for (final b in tunggak.skip(1)) bulanIndo(b)])}.', weight: w6),
          ],
        ],
      ]),
      if (bayar != null)
        AksiBawah(safeArea: false, children: [
          Btn(
            'Kirim bukti ke bendahara',
            () => SharePlus.instance.share(ShareParams(
              text: "Assalamu'alaikum, saya wali dari ${gabungNama([for (final t in buka) t['nama_santri'] as String])}. "
                  'Infaq ${bulanIndo(bayar)} sebesar ${QrisService.formatRupiah(nominal)} sudah saya transfer.',
            )),
            icon: Ikon.send,
          ),
        ]),
    ];
  }

  /// Twelve boxes of one school year, July to June, like the paper card.
  Widget _kartu(KeluargaInfaq k, String ini) {
    final w = context.w;
    final now = DateTime.now();
    final awal = now.month >= 7 ? now.year : now.year - 1;
    final bulan = [for (var i = 0; i < 12; i++) DateTime(awal, 7 + i)];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        border: Border.all(color: w.ink, width: 2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          for (final r in [0, 6])
            Row(children: [for (final d in bulan.sublist(r, r + 6)) Expanded(child: _kotakBulan(w, k, d, ini))]),
        ],
      ),
    );
  }

  Widget _kotakBulan(Warna w, KeluargaInfaq k, DateTime d, String ini) {
    final ym = TpqRepository.currentMonthYm(d);
    final lunas = k.lunas(ym);
    final lewat = ym.compareTo(ini) <= 0 || lunas != null;
    return Semantics(
      label: '${namaBulan[d.month - 1]}: ${lunas == null ? 'tidak ada tagihan' : lunas ? 'lunas' : 'belum bayar'}',
      excludeSemantics: true,
      child: Container(
        height: math.max(72, MediaQuery.textScalerOf(context).scale(44) + 12),
        decoration: BoxDecoration(
          border: Border.all(color: lunas == false ? w.danger : w.line, width: lunas == false ? 2 : 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              child: Tx(namaBulan[d.month - 1].substring(0, 3),
                  size: 14, weight: lewat ? w7 : FontWeight.w400, color: lewat ? w.ink : w.sub),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 24,
              child: lunas == true
                  ? QIcon(Ikon.check, color: w.brand, stroke: 3)
                  : lunas == false
                      ? FittedBox(fit: BoxFit.scaleDown, child: Tx('bayar', size: 14, weight: w7, color: w.danger))
                      : null,
            ),
          ],
        ),
      ),
    );
  }

  bool _adaGambar(String path) => path.isNotEmpty && File(path).existsSync();

  Widget _bayar(String bulan, int nominal, int kode, List<Map<String, Object?>> buka) {
    final gambar = _profile?['qris_image_path'] as String? ?? '';
    final payload = _profile?['qris_static_payload'] as String? ?? '';
    final sah = QrisService.isValidQrisPayload(payload);
    final otomatis = _profile?['qris_mode'] == 'DINAMIS_UNIK' && sah;
    final data = !sah ? null : (otomatis ? QrisService.convertStaticToDynamicQris(payload, nominal) : payload);
    // With automatic amounts the generated code is the one that fills it in.
    final pakaiGambar = !otomatis && _adaGambar(gambar);
    final ada = pakaiGambar || data != null;
    void perbesar() => showDialog<void>(
          context: context,
          builder: (ctx) => Dialog(
            backgroundColor: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: pakaiGambar ? Image.file(File(gambar)) : AspectRatio(aspectRatio: 1, child: KotakQr(data!, size: 280)),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (ada) ...[
              Semantics(
                button: true,
                label: 'Perbesar QRIS',
                child: InkWell(
                  onTap: perbesar,
                  child: SizedBox.square(
                    dimension: 128,
                    child: pakaiGambar ? Image.file(File(gambar), fit: BoxFit.contain) : KotakQr(data!, size: 128),
                  ),
                ),
              ),
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Tx(bulanIndo(bulan), weight: w6),
                  FittedBox(child: Tx(QrisService.formatRupiah(nominal), size: 28, weight: w8)),
                  const SizedBox(height: 4),
                  Tx.sub(otomatis
                      ? 'Nominalnya terisi sendiri saat dipindai.'
                      : 'Bayar tepat sampai angka ${'$kode'.padLeft(3, '0')} supaya mudah dikenali bendahara.'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (ada)
          Center(child: Tautan('Simpan gambar QRIS', () => _guard.run(() => _simpanQris(pakaiGambar ? gambar : null, data))))
        else
          const Tx.sub('TPQ belum memasang QRIS. Transfer ke rekening TPQ atau bayar langsung ke bendahara.'),
      ],
    );
  }

  Future<void> _simpanQris(String? gambar, String? data) async {
    final Uint8List bytes;
    if (gambar != null) {
      bytes = await File(gambar).readAsBytes();
    } else {
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec)..drawRect(const Rect.fromLTWH(0, 0, 720, 720), Paint()..color = Colors.white);
      canvas.translate(40, 40);
      QrPainter(data: data!, version: QrVersions.auto).paint(canvas, const Size.square(640));
      final img = await rec.endRecording().toImage(720, 720);
      bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    }
    final saved = await FilePicker.saveFile(fileName: 'QRIS_TPQ.png', bytes: bytes);
    if (saved != null && mounted) kabarkan(context, 'Gambar QRIS tersimpan');
  }
}
