import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/surah_lookup.dart';
import '../../services/cloud_sync_service.dart';
import '../../services/backup_sync_service.dart';
import '../../services/keluarga_infaq.dart';
import '../../services/qris_service.dart';
import '../../services/tpq_repository.dart';
import '../widgets/account_privacy_sheet.dart';
import '../widgets/qaluna_widgets.dart';
import 'kepala/jadwal_page.dart';
import 'kepala/kunci_keuangan.dart';
import 'kepala/lainnya_pages.dart';
import 'kepala/santri_pages.dart';
import 'kepala/uang_pages.dart';

class KepalaShell extends StatefulWidget {
  final TpqRepository repo;
  final VoidCallback onSwitchRole;

  const KepalaShell({super.key, required this.repo, required this.onSwitchRole});

  @override
  State<KepalaShell> createState() => _KepalaShellState();
}

class _KepalaShellState extends State<KepalaShell> {
  int _tab = 0;
  bool _loading = true;
  bool _financeUnlocked = false;
  Map<String, Object?>? _profile;
  DashboardKpi? _kpi;
  List<Map<String, Object?>> _santriList = [];
  List<Map<String, Object?>> _ustadzList = [];
  List<Map<String, Object?>> _tagihanList = [];
  List<Map<String, Object?>> _kasList = [];
  ({int totalMasuk, int totalKeluar, int saldo}) _kasSummary = (totalMasuk: 0, totalKeluar: 0, saldo: 0);
  List<Map<String, Object?>> _sesiHariIni = [];
  Map<int, Map<String, Object?>> _setoranTerakhir = {};
  DateTime? _cadangan;

  bool _lihatUstadz = false;
  Jilid? _jilid;

  /// Text of the open search field, or null when it is closed.
  String? _cari;
  final _guard = TapGuard();

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final profile = await widget.repo.getProfile();
      final kpi = await widget.repo.getDashboardKpi();
      final santri = await widget.repo.listSantri(activeOnly: true);
      final ustadz = await widget.repo.listUstadz(activeOnly: true);
      final tagihan = await widget.repo.listTagihan();
      final kas = await widget.repo.listKas(limit: 500);
      final kasSum = await widget.repo.getKasSummary();
      final sesi = await widget.repo.listSesiByTanggal(TpqRepository.todayYmd());
      final setoranTerakhir = await widget.repo.latestSetoranBySantri();
      final cadangan = await cadanganTerakhir();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _kpi = kpi;
        _santriList = santri;
        _ustadzList = ustadz;
        _tagihanList = tagihan;
        _kasList = kas;
        _kasSummary = kasSum;
        _sesiHariIni = sesi;
        _setoranTerakhir = setoranTerakhir;
        _cadangan = cadangan;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _kunciMenyala => ((_profile?['app_lock_enabled'] as int?) ?? 0) == 1;
  bool get _terkunci => _kunciMenyala && !_financeUnlocked;
  String get _namaTpq => _profile?['nama_tpq'] as String? ?? 'TPQ';

  void _ke(int tab) => setState(() {
        _tab = tab;
        _jilid = null;
        _cari = null;
        _lihatUstadz = false;
      });

  /// Opens a page and shows the new data afterwards.
  Future<void> _buka(Widget page) async {
    await buka(context, page);
    await _refresh();
  }

  Future<void> _bukaTerkunci(String judul, Widget page) async {
    if (_terkunci) {
      if (!await bukaKunciKeuangan(context, widget.repo, judul) || !mounted) return;
      setState(() => _financeUnlocked = true);
    }
    await _buka(page);
  }

  @override
  Widget build(BuildContext context) {
    if (!_loading && _terkunci && (_tab == 2 || _tab == 3)) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _ke(0);
        },
        child: Scaffold(
          body: PinKeuanganView(
            key: ValueKey(_tab),
            repo: widget.repo,
            title: _tab == 2 ? 'Buka Infaq' : 'Buka Kas',
            onBack: () => _ke(0),
            onOpen: () => setState(() => _financeUnlocked = true),
          ),
        ),
      );
    }
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _ke(0);
      },
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _loading
              ? [
                  BilahJudul(const ['Beranda', 'Santri', 'Infaq', 'Buku kas', 'Lainnya'][_tab]),
                  const Expanded(child: KerangkaMuat('Mengambil data santri')),
                ]
              : switch (_tab) {
                  0 => _beranda(),
                  1 => _santri(),
                  2 => _infaq(),
                  3 => _kas(),
                  _ => _lainnya(),
                },
        ),
        bottomNavigationBar: QalunaNavBar(
          currentIndex: _tab,
          onTap: _ke,
          items: const [
            (icon: Ikon.home, label: 'Beranda', badge: 0),
            (icon: Ikon.people, label: 'Santri', badge: 0),
            (icon: Ikon.card, label: 'Infaq', badge: 0),
            (icon: Ikon.ledger, label: 'Kas', badge: 0),
            (icon: Ikon.more, label: 'Lainnya', badge: 0),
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

  /// Title bar whose search icon turns into a field under the title.
  List<Widget> _bilahCari(String title, String petunjuk, {List<Widget> actions = const []}) => [
        BilahJudul(title, actions: [
          IkonBtn(
            _cari == null ? Ikon.search : Ikon.close,
            _cari == null ? 'Cari' : 'Tutup pencarian',
            () => setState(() => _cari = _cari == null ? '' : null),
          ),
          ...actions,
        ]),
        if (_cari != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextFormField(
              autofocus: _cari!.isEmpty,
              initialValue: _cari,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(hintText: petunjuk),
              onChanged: (v) => setState(() => _cari = v),
            ),
          ),
      ];

  bool _cocok(List<Object?> isi) {
    final q = (_cari ?? '').trim().toLowerCase();
    return q.isEmpty || isi.any((x) => '${x ?? ''}'.toLowerCase().contains(q));
  }

  // ==================== BERANDA ====================
  List<Widget> _beranda() => [
        BilahBeranda(
          title: _namaTpq,
          subtitle: tanggalIndo(DateTime.now()),
          right: AccountMenu(
            nama: _profile?['nama_kepala_tpq'] as String? ?? _namaTpq,
            onRefresh: _refresh,
            onLogout: widget.onSwitchRole,
          ),
        ),
        _isi(padding: const EdgeInsets.only(bottom: 24), [
          Container(
            color: context.w.wash,
            padding: EdgeInsets.fromLTRB(20, _santriList.isEmpty ? 24 : 16, 20, _santriList.isEmpty ? 0 : 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_santriList.isNotEmpty) ...[
                  Tx('${_santriList.length} santri, sampai jilid mana?', size: 20, weight: w7),
                  const SizedBox(height: 8),
                ],
                SantriShelf(
                  santri: [for (final s in _santriList) Jilid.fromLevel(s['level_bacaan'] as String?)],
                  onTap: (j) {
                    _ke(1);
                    setState(() => _jilid = j);
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_santriList.isEmpty)
                  Kosong(
                    'Raknya masih kosong',
                    'Tambah santri pertama. Bukunya akan muncul di rak sesuai jilidnya.',
                    actions: [
                      Btn('Tambah santri', () => _buka(FormSantriPage(repo: widget.repo)), icon: Ikon.plus),
                      Btn('Ambil dari berkas Excel', () async {
                        if (await ambilDariBerkas(context, widget.repo)) await _refresh();
                      }, line: true),
                    ],
                  ),
                ..._pekerjaanHariIni(),
              ],
            ),
          ),
        ]),
      ];

  /// What needs the Kepala today. Every row comes from recorded data.
  List<Widget> _pekerjaanHariIni() {
    final kpi = _kpi!;
    final now = DateTime.now();
    final jadwal = JadwalPage(repo: widget.repo);
    final lama = _lamaTidakSetoran();
    final bulanIni = TpqRepository.currentMonthYm();
    final belum = KeluargaInfaq.kelompokkan(_tagihanList, bulanIni).where((k) => k.terbuka(bulanIni).isNotEmpty);
    final total = belum.fold(0, (n, k) => n + k.terbuka(bulanIni).fold(0, (m, t) => m + (t['nominal_pokok'] as int)));
    final berjalan = _sesiHariIni.where((s) => s['status_sesi'] != 'LIBUR').toList();
    final kosong = berjalan.where((s) => s['status_sesi'] == 'IZIN' && s['ustadz_pengganti_id'] == null);
    // Attendance is kept per TPQ, so it belongs to a class only on one-class days.
    final hadir = kpi.santriHadir > 0 ? '${kpi.santriHadir} dari ${kpi.totalSantriAktif} hadir' : null;

    return [
      if (kpi.isHariLiburTpq)
        RuledRow(title: 'Hari ini TPQ libur', subtitle: 'Semua kelas diliburkan', onTap: () => _buka(jadwal))
      else ...[
        for (final s in berjalan.where((s) => !kosong.contains(s)))
          RuledRow(
            title: berjalan.length == 1 && hadir != null ? '${s['nama_kelas']}, $hadir' : s['nama_kelas'] as String,
            subtitle: '${jamTitik(s['jam_mulai'])}, ${s['nama_ustadz_pengganti'] ?? s['nama_ustadz_utama']}',
            onTap: () => _buka(jadwal),
          ),
        for (final s in kosong)
          RuledRow(
            title: '${s['nama_kelas']} belum ada pengajar',
            subtitle: '${jamTitik(s['jam_mulai'])}, ${s['nama_ustadz_utama']} izin',
            onTap: () async {
              if (await pilihPengganti(context, widget.repo, s)) await _refresh();
            },
          ),
      ],
      if (belum.isNotEmpty)
        RuledRow(
          title: '${belum.length} keluarga belum bayar infaq',
          subtitle: _terkunci
              ? 'Untuk ${namaBulan[now.month - 1]}'
              : '${QrisService.formatRupiah(total)} untuk ${namaBulan[now.month - 1]}',
          onTap: () => _ke(2),
        ),
      if (lama.isNotEmpty)
        RuledRow(
          title: lama.length == 1
              ? '${lama.first.$1['nama']} tidak setoran ${lama.first.$2} hari'
              : '${lama.length} santri tidak setoran lebih dari seminggu',
          subtitle: lama.length == 1
              ? levelRapi(lama.first.$1['level_bacaan'])
              : 'Paling lama ${lama.first.$1['nama']}, ${lama.first.$2} hari',
          onTap: () => lama.length == 1
              ? _buka(DataSantriPage(repo: widget.repo, santriId: lama.first.$1['id'] as int))
              : _ke(1),
        ),
      if (kpi.draftMenunggu > 0)
        RuledRow(
          title: '${kpi.draftMenunggu} catatan santri senior belum diperiksa',
          subtitle: 'Diperiksa ustadz di menu Periksa',
        ),
      if (kpi.setoranHariIni > 0 || (hadir != null && berjalan.length != 1))
        RuledRow(
          title: '${kpi.setoranHariIni} setoran hari ini',
          subtitle: hadir == null ? null : '$hadir di semua kelas',
          onTap: () => _ke(1),
        ),
    ];
  }

  int? _hariLewat(Map<String, Object?> s) {
    final t = DateTime.tryParse(_setoranTerakhir[s['id']]?['tanggal_waktu'] as String? ?? '');
    if (t == null) return null;
    final n = DateTime.now();
    return DateTime.utc(n.year, n.month, n.day).difference(DateTime.utc(t.year, t.month, t.day)).inDays;
  }

  List<(Map<String, Object?>, int)> _lamaTidakSetoran() => [
        for (final s in _santriList)
          if (_hariLewat(s) case final h? when h >= 8) (s, h),
      ]..sort((a, b) => b.$2.compareTo(a.$2));

  // ==================== SANTRI ====================
  List<Widget> _santri() {
    final tampil = [
      for (final s in _santriList)
        if (_cocok([s['nama'], s['nama_wali']]) &&
            (_jilid == null || Jilid.fromLevel(s['level_bacaan'] as String?).key == _jilid!.key))
          s,
    ];
    final kelompok = <String, List<Map<String, Object?>>>{};
    for (final s in tampil) {
      final j = Jilid.fromLevel(s['level_bacaan'] as String?);
      kelompok.putIfAbsent('${Jilid.all.indexWhere((x) => x.key == j.key)}${j.mark}', () => []).add(s);
    }
    final urut = kelompok.keys.toList()..sort();
    return [
      ..._bilahCari('Santri', _lihatUstadz ? 'Nama ustadz' : 'Nama santri atau wali', actions: [
        IkonBtn(
          Ikon.plus,
          _lihatUstadz ? 'Tambah ustadz' : 'Tambah santri',
          () => _buka(_lihatUstadz ? FormUstadzPage(repo: widget.repo) : FormSantriPage(repo: widget.repo)),
        ),
      ]),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Pilihan('${_santriList.length} santri', !_lihatUstadz && _jilid == null, () => _ke(1), tick: false),
            if (_jilid != null)
              Pilihan(_jilid!.key == 'quran' ? "Al-Qur'an" : _jilid!.label, true, () => _ke(1)),
            Pilihan('${_ustadzList.length} ustadz', _lihatUstadz, () {
              _ke(1);
              setState(() => _lihatUstadz = true);
            }, tick: false),
          ],
        ),
      ),
      if (_lihatUstadz)
        _isi([
          for (final u in _ustadzList)
            if (_cocok([u['nama']]))
              RuledRow(
                leading: InisialBulat(u['nama'] as String),
                title: u['nama'] as String,
                subtitle: [
                  if ((u['spesialisasi'] as String? ?? '').isNotEmpty) u['spesialisasi'],
                  if (tampilWa(u['no_wa'] as String?).isNotEmpty) tampilWa(u['no_wa'] as String?) else 'nomor WA belum diisi',
                ].join(', '),
                onTap: () => _buka(FormUstadzPage(repo: widget.repo, existing: u)),
              ),
          if (_ustadzList.isEmpty)
            Kosong('Belum ada ustadz', 'Tambahkan ustadz dengan nomor WA-nya supaya bisa bergabung dari HP sendiri.',
                actions: [Btn('Tambah ustadz', () => _buka(FormUstadzPage(repo: widget.repo)), icon: Ikon.plus)]),
        ])
      else
        _isi([
          for (final k in urut) _kelompok(kelompok[k]!),
          if (tampil.isEmpty)
            _santriList.isEmpty
                ? Kosong('Belum ada santri', 'Tambah satu per satu, atau ambil sekaligus dari berkas Excel.',
                    actions: [Btn('Tambah santri', () => _buka(FormSantriPage(repo: widget.repo)), icon: Ikon.plus)])
                : const Kosong('Tidak ketemu', 'Coba tulis sebagian namanya saja.'),
        ]),
    ];
  }

  Widget _kelompok(List<Map<String, Object?>> anak) {
    final w = context.w;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: w.line))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BookCover(Jilid.fromLevel(anak.first['level_bacaan'] as String?), width: 44),
          const SizedBox(width: 16),
          Expanded(child: Column(children: [for (final s in anak) _barisSantri(w, s)])),
        ],
      ),
    );
  }

  Widget _barisSantri(Warna w, Map<String, Object?> s) {
    final lewat = _hariLewat(s);
    final telat = lewat != null && lewat >= 8;
    final setoran = _setoranTerakhir[s['id']];
    final ayat = setoran != null && KurikulumMateri.perAyat(setoran);
    final kanan = telat
        ? '$lewat hari lalu'
        : setoran?['ayat_selesai'] == null
            ? 'baru'
            : '${ayat ? 'ayat' : 'hal.'} ${setoran!['ayat_selesai']}';
    return InkWell(
      onTap: () => _buka(DataSantriPage(repo: widget.repo, santriId: s['id'] as int)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(child: Tx(s['nama'] as String, weight: w6)),
            const SizedBox(width: 8),
            Tx(kanan, color: telat ? w.danger : w.sub, weight: telat ? w7 : FontWeight.w400),
          ],
        ),
      ),
    );
  }

  // ==================== INFAQ ====================
  static const _lebarBulan = 32.0;

  List<Widget> _infaq() {
    final w = context.w;
    final now = DateTime.now();
    final bulan = [for (var i = 4; i >= 0; i--) TpqRepository.currentMonthYm(DateTime(now.year, now.month - i))];
    final ini = bulan.last;
    final namaBulanIni = namaBulan[now.month - 1];
    final keluarga = KeluargaInfaq.kelompokkan(_tagihanList, ini);
    final belum = keluarga.where((k) => k.terbuka(ini).isNotEmpty).toList();
    final nunggak = keluarga.where((k) => k.belumLunas.isNotEmpty).toList();
    final total = belum.fold(0, (n, k) => n + k.terbuka(ini).fold(0, (m, t) => m + (t['nominal_pokok'] as int)));
    final sudahDitagih = {for (final t in _tagihanList) if (t['periode_bulan'] == ini) t['santri_id']};
    final belumDitagih =
        _santriList.where((s) => s['status_infaq'] != 'BEBAS_INFAQ' && !sudahDitagih.contains(s['id'])).length;
    final tampil = keluarga
        .where((k) => _cocok([k.namaWali, ...k.anak, for (final t in k.belumLunas) t['nominal_qris_unik'], for (final b in k.bulanBelumLunas) KeluargaInfaq.total(k.terbuka(b))]))
        .toList();
    Future<void> tagih() => _guard.run(() async {
          final n = await widget.repo.generateTagihanBulanan(ini);
          await _refresh();
          if (mounted) kabarkan(context, '$n tagihan $namaBulanIni dibuat');
        });

    return [
      ..._bilahCari('Infaq', 'Nama, atau tiga angka terakhir transfer'),
      _isi(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), [
        Tx(
          sudahDitagih.isEmpty
              ? 'Tagihan $namaBulanIni belum dibuat.'
              : belum.isEmpty
                  ? 'Semua keluarga sudah bayar $namaBulanIni.'
                  : '${belum.length} keluarga belum bayar $namaBulanIni, total ${QrisService.formatRupiah(total)}.',
          size: 20,
          weight: w7,
        ),
        if (belumDitagih > 0 && sudahDitagih.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: Tautan('Tagih $belumDitagih santri lagi', tagih, rapat: true),
          ),
        const SizedBox(height: 12),
        if (keluarga.isEmpty)
          Tx.sub(_santriList.isEmpty
              ? 'Tambahkan santri dulu, lalu buat tagihannya di sini.'
              : 'Setiap keluarga mendapat nominal dengan tiga angka khusus, supaya transfernya mudah dikenali.')
        else ...[
          Row(
            children: [
              const Expanded(child: Tx.sub('Keluarga', size: 14)),
              for (final b in bulan)
                Container(
                  width: _lebarBulan,
                  margin: const EdgeInsets.only(left: 4),
                  alignment: Alignment.center,
                  child: FittedBox(
                    child: Tx(
                      namaBulan[int.parse(b.substring(5)) - 1].substring(0, 3),
                      size: 14,
                      color: b == ini ? w.ink : w.sub,
                      weight: b == ini ? w7 : FontWeight.w400,
                    ),
                  ),
                ),
            ],
          ),
          for (final k in tampil) _barisKeluarga(w, k, bulan),
          if (tampil.isEmpty) const Kosong('Tidak ketemu', 'Coba nama wali, nama anak, atau tiga angka terakhirnya.'),
        ],
      ]),
      AksiBawah(
        safeArea: false,
        children: [
          Row(
            children: [
              Expanded(
                child: Btn('Cek transfer', keluarga.isEmpty ? null : () => _buka(CocokkanPage(repo: widget.repo)), line: true),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: sudahDitagih.isEmpty
                    ? Btn('Buat tagihan', _santriList.isEmpty ? null : tagih)
                    : Btn(
                        'Ingatkan lewat WA',
                        satuBaris: true,
                        nunggak.isEmpty
                            ? null
                            : () => _buka(IngatkanPage(repo: widget.repo, profil: _profile, keluarga: nunggak)),
                      ),
              ),
            ],
          ),
        ],
      ),
    ];
  }

  Widget _barisKeluarga(Warna w, KeluargaInfaq k, List<String> bulan) => InkWell(
        onTap: () => _buka(KeluargaPage(
          repo: widget.repo,
          profil: _profile,
          ini: (x) => x.tagihan.any((t) => t['santri_id'] == k.tagihan.first['santri_id']),
        )),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: w.line))),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Tx(k.namaWali, weight: w6),
                    Tx.sub(k.anak.length == 1 ? k.anak.first : '${k.anak.length} anak'),
                  ],
                ),
              ),
              for (final b in bulan) _sel(w, b, k.lunas(b)),
            ],
          ),
        ),
      );

  Widget _sel(Warna w, String bulan, bool? lunas) => Semantics(
        label: '${bulanIndo(bulan)} ${lunas == null ? 'tidak ditagih' : lunas ? 'lunas' : 'belum bayar'}',
        child: Container(
          width: _lebarBulan,
          height: _lebarBulan,
          margin: const EdgeInsets.only(left: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: lunas == true ? w.brand : null,
            border: lunas == null
                ? Border.all(color: w.line)
                : lunas
                    ? null
                    : Border.all(color: w.danger, width: 2),
            borderRadius: BorderRadius.circular(4),
          ),
          child: lunas == true ? QIcon(Ikon.check, size: 16, color: w.paper, stroke: 2.4) : null,
        ),
      );

  // ==================== KAS ====================
  List<Widget> _kas() {
    final w = context.w;
    final tagihan = {for (final t in _tagihanList) t['id']: t};
    final baris = <Widget>[];
    String? hari;
    for (final k in _kasList) {
      final t = tagihan[k['tagihan_infaq_id']];
      final ket = (k['keterangan'] as String? ?? '').trim();
      final kategori = k['kategori'] as String;
      final judul = t != null ? t['nama_wali'] as String : (ket.isEmpty ? kategori : ket);
      final kecil = t != null ? 'Infaq ${t['nama_santri']}' : (ket.isEmpty ? '' : kategori);
      final angka = QrisService.formatRupiah(k['nominal'] as int).replaceAll(RegExp(r'[^0-9.]'), '');
      if (!_cocok([judul, kecil, angka, k['nominal']])) continue;
      final tgl = k['tanggal'] as String;
      if (tgl != hari) {
        hari = tgl;
        baris.add(Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 4),
          child: Tx(
            tgl == TpqRepository.todayYmd() ? 'Hari ini' : tanggalIndo(DateTime.parse(tgl)),
            size: 14,
            weight: w7,
            color: w.sub,
          ),
        ));
      }
      final masuk = k['jenis'] == 'MASUK';
      baris.add(RuledRow(
        title: judul,
        subtitle: kecil,
        padding: 10,
        trailing: Tx('${masuk ? '+' : '-'} $angka', weight: w7, color: masuk ? w.brand : w.danger),
      ));
    }
    return [
      ..._bilahCari('Buku kas', 'Nama, keterangan, atau nominal'),
      _isi([
        Align(
          alignment: Alignment.centerLeft,
          child: FittedBox(child: Tx(QrisService.formatRupiah(_kasSummary.saldo), size: 40, weight: w8)),
        ),
        Tx.sub('Masuk ${QrisService.formatRupiah(_kasSummary.totalMasuk)}, '
            'keluar ${QrisService.formatRupiah(_kasSummary.totalKeluar)}'),
        ...baris,
        if (baris.isEmpty)
          _kasList.isEmpty
              ? const Kosong('Belum ada catatan', 'Infaq yang lunas masuk sendiri ke sini. Uang lain kamu catat di bawah.')
              : const Kosong('Tidak ketemu', 'Coba kata lain atau nominalnya.'),
      ]),
      AksiBawah(
        safeArea: false,
        children: [Btn('Catat uang', () => _buka(CatatUangPage(repo: widget.repo)), icon: Ikon.plus)],
      ),
    ];
  }

  // ==================== LAINNYA ====================
  List<Widget> _lainnya() {
    final w = context.w;
    final email = CloudSyncService.isLoggedIn ? CloudSyncService.client?.auth.currentUser?.email : null;
    final kelas = _sesiHariIni.where((s) => s['status_sesi'] != 'LIBUR').length;
    return [
      const BilahJudul('Lainnya'),
      _isi(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: w.wash, borderRadius: BorderRadius.circular(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Tx.sub('Kode TPQ'),
              Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(child: Tx(_profile?['kode_tpq'] as String? ?? '-', size: 40, weight: w8)),
              ),
              const SizedBox(height: 12),
              Btn('Kirim undangan lewat WA', _undang, icon: Ikon.send),
            ],
          ),
        ),
        const SizedBox(height: 8),
        RuledRow(
          title: 'Jadwal dan libur',
          subtitle: _kpi!.isHariLiburTpq
              ? 'Hari ini libur'
              : kelas == 0
                  ? 'Tidak ada kelas hari ini'
                  : '$kelas kelas hari ini',
          padding: 14,
          onTap: () => _buka(JadwalPage(repo: widget.repo)),
        ),
        RuledRow(
          title: 'QRIS dan tanda tangan',
          subtitle: 'Dipakai di tagihan dan piagam',
          padding: 14,
          onTap: () => _bukaTerkunci('QRIS dan tanda tangan', QrisPage(repo: widget.repo)),
        ),
        RuledRow(
          title: 'Simpan cadangan',
          subtitle: kapanCadangan(_cadangan),
          padding: 14,
          onTap: () => _bukaTerkunci('Simpan cadangan', CadanganPage(repo: widget.repo)),
        ),
        RuledRow(
          title: 'Kunci keuangan',
          subtitle: _kunciMenyala ? 'Menyala' : 'Mati',
          padding: 14,
          onTap: _aturKunci,
        ),
        RuledRow(
          title: 'Profil TPQ',
          subtitle: 'Nama, alamat, dan infaq bulanan',
          padding: 14,
          onTap: () => _bukaTerkunci('Profil TPQ', ProfilTpqPage(repo: widget.repo)),
        ),
        RuledRow(
          title: 'HP santri senior',
          subtitle: 'Kirim daftar santri untuk membantu menyimak',
          padding: 14,
          onTap: _kirimDaftar,
        ),
        RuledRow(
          title: 'Akun dan privasi',
          subtitle: email ?? 'Belum masuk akun Google',
          padding: 14,
          onTap: () => showAccountPrivacySheet(context, onLogout: widget.onSwitchRole),
        ),
      ]),
    ];
  }

  Future<void> _aturKunci() async {
    if (!_kunciMenyala) {
      final pin = await mintaPinBaru(context, 'PIN keuangan', help: 'Dipakai membuka Infaq dan Kas saat HP dipinjam.', simpan: 'Nyalakan');
      if (pin == null) return;
      await KunciKeuangan.pasang(widget.repo, pin);
      _financeUnlocked = true;
      await _refresh();
      if (mounted) kabarkan(context, 'Kunci menyala. PIN diminta setiap aplikasi dibuka.');
      return;
    }
    if (_terkunci) {
      if (!await bukaKunciKeuangan(context, widget.repo, 'Kunci keuangan') || !mounted) return;
      setState(() => _financeUnlocked = true);
    }
    final v = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Tx('Kunci keuangan', size: 20, weight: w7),
              const SizedBox(height: 8),
              RuledRow(title: 'Ganti PIN', onTap: () => Navigator.pop(ctx, 'ganti')),
              RuledRow(title: 'Kunci sekarang', onTap: () => Navigator.pop(ctx, 'kunci')),
              RuledRow(title: 'Matikan kunci', onTap: () => Navigator.pop(ctx, 'mati')),
            ],
          ),
        ),
      ),
    );
    if (v == null || !mounted) return;
    switch (v) {
      case 'ganti':
        final pin = await mintaPinBaru(context, 'PIN keuangan baru');
        if (pin != null) await KunciKeuangan.pasang(widget.repo, pin);
      case 'kunci':
        _financeUnlocked = false;
      case 'mati':
        await KunciKeuangan.matikan(widget.repo);
    }
    await _refresh();
  }

  Future<void> _undang() async {
    final kode = (_profile?['kode_tpq'] as String?) ?? '-';
    final msg = "Assalamu'alaikum. Silakan gunakan aplikasi QALUNA untuk $_namaTpq.\n\n"
        '1. Pasang QALUNA dari Play Store.\n'
        '2. Masuk dengan akun Google, lalu isi kode TPQ: *$kode*\n'
        '3. Pilih peran (Wali Santri / Ustadz)\n'
        '4. Isi nomor WhatsApp Anda yang terdaftar di TPQ.\n\n'
        'Rapor, setoran, dan tagihan anak akan muncul otomatis.';
    await SharePlus.instance.share(ShareParams(text: msg));
    if (!CloudSyncService.isLoggedIn && mounted) {
      kabarkan(context, 'HP ini belum masuk akun Google. Keluar lalu masuk dulu supaya ustadz dan wali bisa bergabung.');
    }
  }

  Future<void> _kirimDaftar() => _guard.run(() async {
        await bagikanBerkas(
          'qaluna_roster_${TpqRepository.todayYmd()}.tpqroster',
          await BackupSyncService.exportTpqRoster(widget.repo.db),
          'Daftar santri QALUNA untuk santri senior',
        );
      });
}
