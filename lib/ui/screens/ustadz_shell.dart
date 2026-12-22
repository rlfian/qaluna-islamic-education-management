import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/surah_arab.dart';
import '../../data/surah_lookup.dart';
import '../../services/backup_sync_service.dart';
import '../../services/cloud_sync_service.dart';
import '../../services/report_pdf_service.dart';
import '../../services/tpq_repository.dart';
import '../../services/wa_service.dart';
import '../widgets/qaluna_widgets.dart';
import 'simak/simak_page.dart';

class UstadzShell extends StatefulWidget {
  final TpqRepository repo;
  final VoidCallback onSwitchRole;
  final int? initialUstadzId;
  final String? initialUstadzNama;

  const UstadzShell({
    super.key,
    required this.repo,
    required this.onSwitchRole,
    this.initialUstadzId,
    this.initialUstadzNama,
  });

  @override
  State<UstadzShell> createState() => _UstadzShellState();
}

class _UstadzShellState extends State<UstadzShell> {
  int _tab = 0;
  bool _loading = true;
  Map<String, Object?>? _profile;
  List<Map<String, Object?>> _santriList = [];
  List<Map<String, Object?>> _ustadzList = [];
  List<Map<String, Object?>> _draftList = [];
  List<Map<String, Object?>> _recentSetoran = [];
  List<Map<String, Object?>> _murajaahQueue = [];
  Map<int, String> _presensi = {};
  Map<int, Map<String, Object?>> _setoranTerakhir = {};
  List<Map<String, Object?>> _sesiHariIni = [];
  int? _ustadzId;

  /// Setoran waiting for internet, or null while online.
  int? _menunggu;

  /// Skipped today, in the order they were skipped; they wait at the end.
  final List<int> _dilewati = [];
  int? _alasanUntuk;
  bool _kabari = true;
  int _jumlahRiwayat = 5;
  final _gulir = ScrollController();
  final _guard = TapGuard();

  /// Notes about santri that are not on this phone's list yet.
  static const _asingKey = 'qaluna_draf_santri_asing_v1';
  static const _kabariKey = 'qaluna_kabari_wali';
  List<Map<String, dynamic>> _asing = [];

  @override
  void initState() {
    super.initState();
    _ustadzId = widget.initialUstadzId;
    _refresh();
  }

  @override
  void dispose() {
    _gulir.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final profile = await widget.repo.getProfile();
      final santri = await widget.repo.listSantri(activeOnly: true);
      final ustadz = await widget.repo.listUstadz(activeOnly: true);
      final drafts = await widget.repo.listSetoran(statusVerifikasi: 'DRAFT');
      final recent = await widget.repo.listSetoran(statusVerifikasi: 'VERIFIED', limit: 30);
      final murajaah = await widget.repo.listWajibMurajaahHariIni();
      final presensi = await widget.repo.getPresensiByTanggal(TpqRepository.todayYmd());
      final terakhir = await widget.repo.latestSetoranBySantri();
      final sesi = await widget.repo.listSesiByTanggal(TpqRepository.todayYmd());
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _setoranTerakhir = terakhir;
        _sesiHariIni = sesi;
        _profile = profile;
        _santriList = santri;
        _ustadzList = ustadz;
        _draftList = drafts;
        _recentSetoran = recent;
        _murajaahQueue = murajaah;
        _presensi = {for (final s in santri) s['id'] as int: presensi[s['id'] as int] ?? 'HADIR'};
        _kabari = prefs.getBool(_kabariKey) ?? true;
        _asing = [
          for (final x in jsonDecode(prefs.getString(_asingKey) ?? '[]') as List) Map<String, dynamic>.from(x as Map),
        ];
        _ustadzId ??= ustadz.firstOrNull?['id'] as int?;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
    final n = await CloudSyncService.menungguInternet(widget.repo);
    if (mounted && n != _menunggu) setState(() => _menunggu = n);
  }

  String get _namaUstadz =>
      _ustadzList.where((u) => u['id'] == _ustadzId).firstOrNull?['nama'] as String? ??
      widget.initialUstadzNama ??
      'Ustadz';

  // ==================== SIMAK ====================
  Future<void> _simak(int santriId, {Bacaan? bacaan}) => _guard.run(() async {
        final s = _santriList.firstWhere((s) => s['id'] == santriId);
        final riwayat = await widget.repo.listSetoran(santriId: santriId, statusVerifikasi: 'VERIFIED');
        if (!mounted) return;
        final last = riwayat.firstOrNull;
        final punyaWa = WaService.normalizeWaNumber(s['no_wa_wali'] as String?) != null;
        final hasil = await buka<Object>(
          context,
          SimakPage(
            nama: s['nama'] as String,
            terakhir: terakhirSingkat(last),
            bacaan: bacaan ??
                Bacaan.berikutnya(riwayat, s['level_bacaan'] as String? ?? '',
                    metodeUtama: _profile?['metode_bacaan_default'] as String? ?? 'IQRO'),
            kabari: _kabari && punyaWa,
            riwayat: riwayat,
          ),
        );
        if (hasil == null) return;
        if (hasil is! HasilSimak) {
          setState(() {
            _dilewati
              ..remove(santriId)
              ..add(santriId);
          });
          return;
        }
        await _simpanSetoran(s, hasil, punyaWa: punyaWa);
      });

  Future<void> _simpanSetoran(Map<String, Object?> s, HasilSimak h, {required bool punyaWa}) async {
    final b = h.bacaan;
    final capaian = b.capaian(lulus: h.lulus);
    final id = await widget.repo.recordSetoran(
      santriId: s['id'] as int,
      ustadzId: _ustadzId,
      metodeBacaan: b.metode,
      nomorSurat: b.ayat ? b.nomorSurat : null,
      suratAtauJilid: b.materi,
      ayatMulai: b.mulai,
      ayatSelesai: b.selesai,
      ayatAtauHalaman: capaian,
      isLulusTasmi: h.lulus,
      nilaiKelancaran: h.nilai,
      nilaiTajwid: h.tajwid,
      catatanUstadz: h.catatan,
      audioPath: h.audio,
      pencatatNama: _namaUstadz,
    );
    _dilewati.remove(s['id']);
    // Without a number the switch starts off; that says nothing about the habit.
    if (punyaWa && h.kabari != _kabari) {
      await (await SharedPreferences.getInstance()).setBool(_kabariKey, h.kabari);
    }
    await _refresh();
    if (!mounted) return;
    setState(() => _tab = 0);
    // Back to whose turn it is.
    if (_gulir.hasClients) _gulir.jumpTo(0);
    final panggilan = (s['nama'] as String).split(' ').first;
    kabarkan(
      context,
      '$panggilan ${h.nilai == 'ULANG' ? 'mengulang' : h.nilai.toLowerCase()}, tersimpan',
      aksi: 'Urungkan',
      onAksi: () async {
        await widget.repo.deleteSetoran(id);
        await _refresh();
      },
    );
    if (h.kabari) await _kabariWali(s, id, '${b.materi} ($capaian)', h.nilai, h.tajwid, h.catatan);
  }

  Future<void> _kabariWali(
      Map<String, Object?> s, int setoranId, String materi, String nilai, String tajwid, String catatan) async {
    final msg = WaService.buildSetoranMessage(
      namaTpq: _profile?['nama_tpq'] as String? ?? 'TPQ',
      namaSantri: s['nama'] as String? ?? s['nama_santri'] as String,
      materi: materi,
      nilai: '$nilai (Tajwid $tajwid)',
      catatan: catatan,
      customTemplate: _profile?['template_wa_setoran'] as String?,
      linkRaporWeb: ReportPdfService.buildRaporWebUrl(
        appsScriptBaseUrl: _profile?['rapor_apps_script_url'] as String?,
        kodeAksesRapor: s['kode_akses_rapor'] as String,
      ),
    );
    await widget.repo.markWaTerkirim(setoranId);
    if (await WaService.openWhatsAppChat(s['no_wa_wali'] as String?, msg)) return;
    await Clipboard.setData(ClipboardData(text: msg));
    if (mounted) kabarkan(context, 'Setoran tersimpan. WhatsApp tidak bisa dibuka, jadi pesannya disalin.');
  }

  Future<void> _perbaiki(Map<String, Object?> r, {bool draf = false}) async {
    final h = await buka<Object>(context, PerbaikiPage(nama: r['nama_santri'] as String, setoran: r, draf: draf));
    if (h == null) return;
    final id = r['id'] as int;
    if (h is HasilSimak) {
      await widget.repo.updateSetoran(
        setoranId: id,
        metodeBacaan: h.bacaan.metode,
        nomorSurat: h.bacaan.nomorSurat,
        suratAtauJilid: h.bacaan.materi,
        ayatMulai: h.bacaan.mulai,
        ayatSelesai: h.bacaan.selesai,
        ayatAtauHalaman: h.bacaan.capaian(lulus: h.lulus),
        isLulusTasmi: h.lulus,
        nilaiKelancaran: h.nilai,
        nilaiTajwid: h.tajwid,
        catatanUstadz: h.catatan,
      );
    } else if (draf) {
      await widget.repo.verifyDraftSetoran(id, approve: false, ustadzId: _ustadzId);
    } else {
      await widget.repo.deleteSetoran(id);
    }
    await _refresh();
    if (mounted) kabarkan(context, h is HasilSimak ? 'Perubahan tersimpan' : 'Setoran dihapus');
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _tab = 0);
        },
        child: Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _loading
                ? [
                    BilahJudul(const ['Hari ini', 'Absen', 'Murajaah', 'Periksa'][_tab]),
                    const Expanded(child: KerangkaMuat('Mengambil data santri')),
                  ]
                : switch (_tab) {
                    0 => _hariIni(),
                    1 => _absen(),
                    2 => _murajaah(),
                    _ => _periksa(),
                  },
          ),
          bottomNavigationBar: QalunaNavBar(
            currentIndex: _tab,
            onTap: (i) => setState(() {
              if (_gulir.hasClients) _gulir.jumpTo(0);
              _tab = i;
              _alasanUntuk = null;
            }),
            items: [
              (icon: Ikon.home, label: 'Hari ini', badge: 0),
              (icon: Ikon.check, label: 'Absen', badge: 0),
              (icon: Ikon.repeat, label: 'Murajaah', badge: _murajaahQueue.length),
              (icon: Ikon.people, label: 'Periksa', badge: _draftList.length + _asing.length),
            ],
          ),
        ),
      );

  Widget _isi(List<Widget> children, {EdgeInsets padding = const EdgeInsets.fromLTRB(20, 0, 20, 24)}) => Expanded(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(controller: _gulir, padding: padding, children: children),
        ),
      );

  /// Today's class of this ustadz: the one still running or coming up.
  Map<String, Object?>? get _sesiSaya {
    final saya = [
      for (final s in _sesiHariIni)
        if (s['status_sesi'] != 'LIBUR' &&
            (s['ustadz_pengganti_id'] ?? s['ustadz_utama_id']) == widget.initialUstadzId)
          s,
    ];
    final now = TimeOfDay.now();
    final jam = '${'${now.hour}'.padLeft(2, '0')}:${'${now.minute}'.padLeft(2, '0')}';
    return saya.where((s) => (s['jam_selesai'] as String).compareTo(jam) >= 0).firstOrNull ?? saya.lastOrNull;
  }

  // ==================== HARI INI ====================
  List<Widget> _hariIni() {
    final w = context.w;
    final sesi = _sesiSaya;
    final hariIni = TpqRepository.todayYmd();
    bool sudah(Map<String, Object?> s) =>
        (_setoranTerakhir[s['id']]?['tanggal_waktu'] as String? ?? '').startsWith(hariIni);
    bool hadir(Map<String, Object?> s) => _presensi[s['id']] == 'HADIR';

    // Compare ids: on Android the database hands out a new row object on every read.
    final antre = _santriList.where((s) => hadir(s) && !sudah(s)).toList()
      ..sort((a, b) => _dilewati.indexOf(a['id'] as int).compareTo(_dilewati.indexOf(b['id'] as int)));
    final berikut = antre.skip(1).toList();
    final selesai = _santriList.where(sudah).toList();
    final absen = _santriList.where((s) => !hadir(s) && !sudah(s)).toList();

    return [
      BilahBeranda(
        title: sesi?['nama_kelas'] as String? ?? _profile?['nama_tpq'] as String? ?? 'Hari ini',
        subtitle: sesi == null
            ? tanggalIndo(DateTime.now())
            : '${_jam(sesi['jam_mulai'])} sampai ${_jam(sesi['jam_selesai'])}, ${sesi['ruangan']}',
        right: AccountMenu(nama: _namaUstadz, onRefresh: _refresh, onLogout: widget.onSwitchRole),
      ),
      if (_menunggu != null)
        Container(
          color: w.wash,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              const QIcon(Ikon.off, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Tx(_menunggu == 0
                    ? 'Tidak ada internet. Setoran tetap bisa dicatat.'
                    : 'Tidak ada internet. $_menunggu setoran aman di HP dan dikirim nanti.'),
              ),
            ],
          ),
        ),
      _isi(padding: const EdgeInsets.only(bottom: 24), [
        if (antre.isNotEmpty)
          _giliran(antre.first)
        else
          Container(
            color: w.wash,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _santriList.isEmpty
                ? const Kosong('Belum ada santri', 'Kepala TPQ menambahkan santri dari HP-nya, lalu muncul di sini.')
                : const Kosong('Semua sudah disimak', 'Tidak ada santri yang masih menunggu.'),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (berikut.isNotEmpty) ...[
                JudulBagian('Berikutnya', right: Tx.sub('${berikut.length} santri', size: 14)),
                for (final s in berikut) _barisSantri(s, _keterangan(s)),
              ],
              if (selesai.isNotEmpty) ...[
                const SizedBox(height: 12),
                JudulBagian('Sudah disimak', right: Tx.sub('${selesai.length} santri', size: 14)),
                for (final s in selesai)
                  _barisSantri(
                    s,
                    '${isiSetoran(_setoranTerakhir[s['id']]!)}, ${sentenceCase(_setoranTerakhir[s['id']]!['nilai_kelancaran']).toLowerCase()}',
                  ),
              ],
              if (absen.isNotEmpty) ...[
                const SizedBox(height: 12),
                JudulBagian('Tidak hadir', right: Tx.sub('${absen.length} santri', size: 14)),
                for (final s in absen) _barisSantri(s, sentenceCase(_presensi[s['id']])),
              ],
            ],
          ),
        ),
      ]),
    ];
  }

  String _jam(Object? j) => (j as String).replaceAll(':', '.');

  String _keterangan(Map<String, Object?> s) {
    final j = Jilid.fromLevel(s['level_bacaan'] as String?);
    final last = _setoranTerakhir[s['id']];
    final t = DateTime.tryParse(last?['tanggal_waktu'] as String? ?? '');
    final now = DateTime.now();
    final hari = t == null
        ? 0
        : DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(t.year, t.month, t.day)).inDays;
    if (last == null || hari >= 8) {
      final buku = j.key == 'lain' ? levelRapi(s['level_bacaan']) : j.label;
      return last == null ? '$buku, belum pernah setoran' : '$buku, $hari hari tidak setoran';
    }
    return jilidDanLanjutan(s['level_bacaan'], last);
  }

  Widget _barisSantri(Map<String, Object?> s, String ket) => RuledRow(
        leading: BookCover(Jilid.fromLevel(s['level_bacaan'] as String?)),
        title: s['nama'] as String,
        subtitle: ket,
        padding: 8,
        onTap: () => _simak(s['id'] as int),
      );

  Widget _giliran(Map<String, Object?> s) {
    final jilid = Jilid.fromLevel(s['level_bacaan'] as String?);
    final c = jilid.onColor;
    return CoverPanel(
      jilid: jilid,
      minHeight: 220,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Tx('Giliran sekarang', size: 14, weight: w6, color: c),
                    Tx(s['nama'] as String, size: 28, weight: w8, color: c, maxLines: 3),
                    const SizedBox(height: 4),
                    Tx(lanjutan(_setoranTerakhir[s['id']]), color: c),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              TandaJilid(jilid),
            ],
          ),
          const SizedBox(height: 40),
          Btn('Mulai simak', () => _simak(s['id'] as int),
              fill: Colors.white, color: const Color(0xFF16211C)),
        ],
      ),
    );
  }

  // ==================== ABSEN ====================
  List<Widget> _absen() {
    final hadir = _presensi.values.where((v) => v == 'HADIR').length;
    return [
      BilahJudul('Absen', actions: [
        if (_sesiSaya != null)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 170),
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Tx.sub(_sesiSaya!['nama_kelas'] as String, maxLines: 2, align: TextAlign.end),
            ),
          ),
      ]),
      _isi([
        const Tx.sub('Semua dianggap hadir. Ketuk nama yang tidak datang.'),
        const SizedBox(height: 8),
        for (final s in _santriList) ..._barisAbsen(s),
        if (_santriList.isEmpty) const Kosong('Belum ada santri', 'Kepala TPQ menambahkan santri dari HP-nya.'),
      ]),
      AksiBawah(
        safeArea: false,
        children: [
          Btn(
            'Simpan, $hadir hadir',
            _santriList.isEmpty
                ? null
                : () => _guard.run(() async {
                      await widget.repo.saveBatchPresensi(TpqRepository.todayYmd(), _presensi);
                      _alasanUntuk = null;
                      await _refresh();
                      if (mounted) kabarkan(context, 'Absen hari ini tersimpan');
                    }),
          ),
        ],
      ),
    ];
  }

  List<Widget> _barisAbsen(Map<String, Object?> s) {
    final w = context.w;
    final id = s['id'] as int;
    final nama = s['nama'] as String;
    final status = _presensi[id] ?? 'HADIR';
    final ada = status == 'HADIR';
    if (_alasanUntuk == id) {
      return [
        Container(
          color: w.wash,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Tx('$nama tidak datang karena', weight: w6),
              const SizedBox(height: 8),
              PilihanBaris(const [('IZIN', 'Izin'), ('SAKIT', 'Sakit'), ('ALFA', 'Alfa')], ada ? null : status, (v) {
                setState(() {
                  _presensi[id] = v;
                  _alasanUntuk = null;
                });
              }),
              const SizedBox(height: 4),
              Center(
                child: Tautan('Ternyata hadir', () {
                  setState(() {
                    _presensi[id] = 'HADIR';
                    _alasanUntuk = null;
                  });
                }),
              ),
            ],
          ),
        ),
      ];
    }
    return [
      InkWell(
        onTap: () => setState(() => _alasanUntuk = id),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: w.line))),
          child: Row(
            children: [
              Expanded(child: Tx(nama, weight: w6)),
              const SizedBox(width: 12),
              Tx(sentenceCase(status), color: ada ? w.sub : w.danger, weight: ada ? FontWeight.w400 : w7),
              const SizedBox(width: 12),
              QIcon(ada ? Ikon.check : Ikon.down, size: 20, color: ada ? w.brand : w.danger, stroke: ada ? 2.4 : 2),
            ],
          ),
        ),
      ),
    ];
  }

  // ==================== MURAJAAH ====================
  List<Widget> _murajaah() {
    final anak = <int, List<Map<String, Object?>>>{};
    for (final m in _murajaahQueue) {
      anak.putIfAbsent(m['santri_id'] as int, () => []).add(m);
    }
    return [
      const BilahJudul('Murajaah'),
      _isi([
        if (anak.isEmpty)
          const Kosong('Tidak ada yang diulang', 'Surat yang sudah hafal muncul lagi di sini setelah 3, 7, 14, lalu 30 hari.')
        else
          const Tx.sub('Hafalan yang waktunya diulang hari ini.'),
        for (final (i, l) in anak.values.indexed) ...[
          SizedBox(height: i == 0 ? 16 : 20),
          JudulBagian(l.first['nama_santri'] as String),
          for (final m in l) _barisMurajaah(m),
        ],
        if (_recentSetoran.isNotEmpty) ...[
          const SizedBox(height: 20),
          const JudulBagian('Setoran terakhir'),
          for (final r in _recentSetoran.take(_jumlahRiwayat))
            RuledRow(
              title: '${(r['nama_santri'] as String).split(' ').first}, ${_ringkas(r)}',
              subtitle: '${sentenceCase(r['nilai_kelancaran'])}, tajwid ${r['nilai_tajwid']}',
              trailing: Tautan('Perbaiki', () => _perbaiki(r), rapat: true),
            ),
          if (_recentSetoran.length > _jumlahRiwayat)
            Align(
              alignment: Alignment.centerLeft,
              child: Tautan('Tampilkan ${_recentSetoran.length} setoran', () => setState(() => _jumlahRiwayat = 30), rapat: true),
            ),
        ],
      ]),
    ];
  }

  String _ringkas(Map<String, Object?> r) {
    final metode = r['metode_bacaan'] as String;
    if (KurikulumMateri.isQuranAyatBased(metode) || KurikulumMateri.isMateriLepas(metode)) {
      // Short, so it stays on one line beside the button.
      return isiSetoran(r).replaceFirst(' ayat ', ' ').replaceFirst(' halaman ', ' hal. ');
    }
    final j = Jilid.fromLevel(r['surat_atau_jilid'] as String?);
    return '${j.label.toLowerCase()} hal. ${r['ayat_selesai']}';
  }

  Widget _barisMurajaah(Map<String, Object?> m) {
    final tempo = DateTime.parse(m['jadwal_murajaah_berikutnya'] as String);
    final n = DateTime.now();
    final telat = DateTime.utc(n.year, n.month, n.day).difference(DateTime.utc(tempo.year, tempo.month, tempo.day)).inDays;
    final nomor = m['nomor_surat'] as int;
    final nama = m['nama_surat'] as String;
    return RuledRow(
      title: nama,
      subtitle: telat > 0 ? 'Terlambat $telat hari' : 'Hari ini',
      urgent: telat > 0,
      padding: 8,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MediaQuery.withClampedTextScaling(maxScaleFactor: 1.15, child: Arab(namaSuratArab(nomor))),
          const SizedBox(width: 12),
          Btn('Uji', () {
            final b = Bacaan('MURAJAAH', nama, nomorSurat: nomor);
            _simak(m['santri_id'] as int, bacaan: b.rentang(1, b.maxAyat ?? 1));
          }, hug: true, line: true, height: 48),
        ],
      ),
    );
  }

  // ==================== PERIKSA ====================
  List<Widget> _periksa() {
    final jumlah = _draftList.length + _asing.length;
    final dari = {
      for (final d in [..._draftList, ..._asing]) (d['pencatat_nama'] as String? ?? '').trim(),
    }.where((x) => x.isNotEmpty).toList();
    return [
      const BilahJudul('Periksa'),
      _isi([
        if (jumlah == 0)
          const Kosong('Semua sudah diperiksa', 'Catatan santri senior muncul di sini sebelum masuk ke rapor.')
        else
          Tx.sub('$jumlah catatan${dari.length == 1 ? ' dari ${dari.first}' : ''}. Wali baru bisa melihatnya setelah kamu setujui.'),
        for (final d in _draftList)
          _catatan(
            Jilid.dariSetoran(d),
            d['nama_santri'] as String,
            d,
            Btn('Ubah', () => _perbaiki(d, draf: true), line: true, height: 48),
            Btn('Setujui', () => _setujui(d), height: 48),
          ),
        for (final d in _asing)
          _catatan(
            Jilid.dariSetoran(d),
            d['temp_nama_santri'] as String? ?? 'Tanpa nama',
            d,
            Btn('Lewati', () => _lewatiAsing(d), line: true, height: 48),
            Btn('Tambah santri', () => _tambahAsing(d), line: true, height: 48),
            asing: true,
          ),
        const SizedBox(height: 16),
        Btn('Terima berkas dari HP pembantu', () => _guard.run(_terimaBerkas), line: true),
      ]),
    ];
  }

  /// The level a new child gets from its first note.
  String _levelDari(Map<String, Object?> d) {
    final j = Jilid.dariSetoran(d);
    if (j.key != 'quran') return d['surat_atau_jilid'] as String? ?? '';
    return KurikulumMateri.perAyat(d) && j.mark == '30' ? 'Juz 30' : "Al-Qur'an";
  }

  Widget _catatan(Jilid j, String nama, Map<String, Object?> d, Widget kiri, Widget kanan, {bool asing = false}) {
    final catatan = (d['catatan_ustadz'] as String? ?? '').trim();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.w.line))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              BookCover(j, width: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [Tx(nama, weight: w6), Tx.sub('${isiSetoran(d)}, ${artiNilai(d['nilai_kelancaran'])}')],
                ),
              ),
            ],
          ),
          if (asing || catatan.isNotEmpty) ...[
            const SizedBox(height: 12),
            if (catatan.isNotEmpty) Tx('"$catatan"'),
            if (asing) const Tx('Nama ini belum ada di daftar santri.'),
          ],
          const SizedBox(height: 12),
          Row(children: [Expanded(child: kiri), const SizedBox(width: 8), Expanded(child: kanan)]),
        ],
      ),
    );
  }

  Future<void> _setujui(Map<String, Object?> d) => _guard.run(() async {
        await widget.repo.verifyDraftSetoran(d['id'] as int, approve: true, ustadzId: _ustadzId);
        await _refresh();
        if (!mounted) return;
        final adaWa = WaService.normalizeWaNumber(d['no_wa_wali'] as String?) != null;
        kabarkan(
          context,
          '${(d['nama_santri'] as String).split(' ').first} disetujui',
          aksi: adaWa ? 'Kabari wali' : null,
          onAksi: () => _kabariWali(
            d,
            d['id'] as int,
            '${d['surat_atau_jilid']} (${d['ayat_atau_halaman']})',
            d['nilai_kelancaran'] as String,
            d['nilai_tajwid'] as String,
            d['catatan_ustadz'] as String? ?? '',
          ),
        );
      });

  Future<void> _simpanAsing(List<Map<String, dynamic>> isi) async =>
      (await SharedPreferences.getInstance()).setString(_asingKey, jsonEncode(isi));

  Future<void> _lewatiAsing(Map<String, dynamic> d) async {
    if (!await tanyakan(context, 'Lewati catatan ini?', 'Catatan ${d['temp_nama_santri'] ?? ''} dibuang dari daftar.', 'Lewati')) {
      return;
    }
    await _simpanAsing([for (final x in _asing) if (x['sync_uuid'] != d['sync_uuid']) x]);
    await _refresh();
  }

  Future<void> _tambahAsing(Map<String, dynamic> d) => _guard.run(() async {
        // Every note about the same new child follows along.
        final sama = [for (final x in _asing) if (x['santri_uuid'] == d['santri_uuid']) x];
        await widget.repo.importTpqDrafts(
          [
            for (final x in sama)
              {
                ...x,
                if (x['temp_level_bacaan'] == null && Jilid.fromLevel(_levelDari(x)).key != 'lain')
                  'temp_level_bacaan': _levelDari(x),
              },
          ],
          newSantriResolution: {d['santri_uuid'] as String: -1},
        );
        await _simpanAsing([for (final x in _asing) if (x['santri_uuid'] != d['santri_uuid']) x]);
        await _refresh();
        if (mounted) kabarkan(context, '${d['temp_nama_santri']} masuk daftar santri. Setorannya tinggal disetujui.');
      });

  Future<void> _terimaBerkas() async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty || files.first.path == null) return;
    final List<Map<String, dynamic>> drafts;
    try {
      drafts = BackupSyncService.parseAndVerifyTpqDraft(utf8.decode(await File(files.first.path!).readAsBytes()));
    } catch (_) {
      if (mounted) await showActionMessage(context, 'Berkas ini bukan catatan dari santri senior. Pilih berkas berakhiran .tpqdraft.');
      return;
    }
    final out = await widget.repo.importTpqDrafts(drafts);
    final punya = {for (final x in _asing) x['sync_uuid']};
    await _simpanAsing([..._asing, for (final x in out.unresolvedNewSantri) if (!punya.contains(x['sync_uuid'])) x]);
    await _refresh();
    if (!mounted) return;
    final n = out.imported + out.unresolvedNewSantri.where((x) => !punya.contains(x['sync_uuid'])).length;
    kabarkan(context, n == 0 ? 'Isi berkas ini sudah pernah diterima' : '$n catatan diterima');
  }
}

/// "Terakhir halaman 18, lancar" for the top of the listening page.
String terakhirSingkat(Map<String, Object?>? r) {
  if (r == null) return 'Setoran pertama';
  final nilai = sentenceCase(r['nilai_kelancaran']).toLowerCase();
  if (KurikulumMateri.isMateriLepas(r['metode_bacaan'] as String)) return 'Terakhir ${r['surat_atau_jilid']}, $nilai';
  return KurikulumMateri.perAyat(r)
      ? 'Terakhir ${r['surat_atau_jilid']} ayat ${r['ayat_selesai']}, $nilai'
      : 'Terakhir halaman ${r['ayat_selesai']}, $nilai';
}

/// Grade in the words a senior santri uses.
String artiNilai(Object? nilai) => switch (nilai) {
      'LANCAR' => 'lancar',
      'CUKUP' => 'dibantu',
      _ => 'perlu diulang',
    };
