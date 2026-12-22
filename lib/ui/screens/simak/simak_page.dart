import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:share_plus/share_plus.dart';

import '../../../data/surah_arab.dart';
import '../../../data/surah_lookup.dart';
import '../../widgets/qaluna_widgets.dart';

/// What a santri reads and how far.
class Bacaan {
  final String metode;
  final int? nomorSurat;
  final String materi;
  final int mulai;
  final int selesai;

  const Bacaan(this.metode, this.materi, {this.nomorSurat, this.mulai = 1, this.selesai = 1});

  bool get ayat => KurikulumMateri.isQuranAyatBased(metode);
  bool get lepas => KurikulumMateri.isMateriLepas(metode);
  int? get maxAyat => ayat ? SurahLookup.byNomor(nomorSurat ?? 0)?.jumlahAyat : null;
  Jilid get jilid => ayat ? Jilid.fromLevel('Juz 30') : (lepas ? Jilid.lain : Jilid.fromLevel(materi));

  Bacaan rentang(int a, int b) => Bacaan(metode, materi, nomorSurat: nomorSurat, mulai: a, selesai: b);

  /// Text kept in the record and shown to parents.
  String capaian({bool lulus = false}) => ayat
      ? 'ayat $mulai-$selesai${lulus ? " (Lulus Tasmi')" : ''}'
      : lepas
      ? 'hafalan'
      : mulai == selesai
      ? 'hal. $selesai'
      : 'hal. $mulai-$selesai';

  factory Bacaan.dariSetoran(Map<String, Object?> r) => Bacaan(
    r['metode_bacaan'] as String,
    r['surat_atau_jilid'] as String,
    nomorSurat: r['nomor_surat'] as int?,
    mulai: r['ayat_mulai'] as int? ?? 1,
    selesai: r['ayat_selesai'] as int? ?? r['ayat_mulai'] as int? ?? 1,
  );

  static Bacaan? dariPilihan(MateriSelection? m) {
    if (m == null) return null;
    final b = Bacaan(m.metodeBacaan, m.suratAtauJilid, nomorSurat: m.nomorSurat);
    return b.ayat ? b.rentang(1, m.metodeBacaan == 'MURAJAAH' ? b.maxAyat! : math.min(5, b.maxAyat!)) : b;
  }

  /// The next lesson: after the last setoran, the same part when it has to be
  /// repeated, or the start of the santri's own level.
  factory Bacaan.berikutnya(List<Map<String, Object?>> riwayat, String level, {String metodeUtama = 'IQRO'}) {
    final r = riwayat
        .where((r) => !KurikulumMateri.isMateriLepas(r['metode_bacaan'] as String) && r['metode_bacaan'] != 'MURAJAAH')
        .firstOrNull;
    if (r != null) {
      final b = Bacaan.dariSetoran(r);
      if (r['nilai_kelancaran'] == 'ULANG') return b.ayat ? b : b.rentang(b.selesai, b.selesai);
      if (!b.ayat) return b.rentang(b.selesai + 1, b.selesai + 1);
      final max = b.maxAyat ?? 286;
      if (b.selesai < max) return b.rentang(b.selesai + 1, math.min(b.selesai + 5, max));
      // Juz 30 is memorised from its end, so the surah before this one is next.
      final lanjut = b.metode == 'TAHFIDZ_BARU'
          ? SurahLookup.byNomor((b.nomorSurat ?? 1) - 1)
          : SurahLookup.byNomor((b.nomorSurat ?? 114) + 1);
      if (lanjut == null) return b.rentang(1, max);
      return Bacaan(b.metode, lanjut.nama, nomorSurat: lanjut.nomor, selesai: math.min(5, lanjut.jumlahAyat));
    }
    if (Jilid.fromLevel(level).key == 'quran') {
      return const Bacaan('TAHFIDZ_BARU', 'An-Nas', nomorSurat: 114, selesai: 6);
    }
    final metode = KurikulumMateri.metodeUtama.firstWhere(
      (m) => level.toLowerCase().startsWith(KurikulumMateri.labelMetode(m).toLowerCase()),
      orElse: () => metodeUtama,
    );
    return Bacaan(metode, level.isEmpty ? 'Iqro Jilid 1' : level);
  }
}

class HasilSimak {
  final Bacaan bacaan;
  final bool lulus;
  final String nilai;
  final String tajwid;
  final String catatan;
  final String? audio;
  final bool kabari;

  const HasilSimak(
    this.bacaan, {
    this.lulus = false,
    required this.nilai,
    required this.tajwid,
    this.catatan = '',
    this.audio,
    this.kabari = false,
  });
}

/// Listening to one santri. A tap on a grade ends the page with a [HasilSimak];
/// "Lewati" ends it with the text 'lewati'.
class SimakPage extends StatefulWidget {
  final String nama;

  /// The last lesson, such as "Terakhir halaman 18, lancar".
  final String terakhir;
  final Bacaan bacaan;

  /// A senior santri: a note for the ustadz instead of tajwid and WhatsApp.
  final bool pembantu;
  final bool kabari;

  const SimakPage({
    super.key,
    required this.nama,
    required this.terakhir,
    required this.bacaan,
    this.pembantu = false,
    this.kabari = true,
  });

  @override
  State<SimakPage> createState() => _SimakPageState();
}

class _SimakPageState extends State<SimakPage> {
  late Bacaan _b = widget.bacaan;
  bool _lulus = false;
  String? _tajwid;
  late bool _kabari = widget.kabari;
  final _catatan = TextEditingController();
  AudioRecorder? _perekam;
  bool _merekam = false;
  String? _audio;

  @override
  void dispose() {
    _catatan.dispose();
    _perekam?.dispose();
    super.dispose();
  }

  Future<void> _ganti() async {
    final b = Bacaan.dariPilihan(await showMateriPickerSheet(context, initialMetode: _b.metode));
    if (b == null || !mounted) return;
    setState(() {
      _b = b;
      _lulus = false;
    });
  }

  Future<void> _nilai(String nilai) async {
    if (_merekam) await _rekam();
    if (!mounted) return;
    HapticFeedback.lightImpact();
    Navigator.pop(
      context,
      HasilSimak(
        _b,
        lulus: _lulus,
        nilai: nilai,
        tajwid: _tajwid ?? 'B+',
        catatan: _catatan.text.trim(),
        audio: _audio,
        kabari: _kabari && !widget.pembantu,
      ),
    );
  }

  Future<void> _rekam() async {
    final rec = _perekam ??= AudioRecorder();
    if (_merekam) {
      final path = await rec.stop();
      if (mounted) {
        setState(() {
          _merekam = false;
          _audio = path;
        });
      }
      return;
    }
    if (!await rec.hasPermission()) {
      if (mounted) kabarkan(context, 'Izinkan mikrofon dulu supaya bisa merekam.');
      return;
    }
    final path = p.join((await getTemporaryDirectory()).path, 'tasmi_${DateTime.now().millisecondsSinceEpoch}.m4a');
    await rec.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 32000, numChannels: 1, sampleRate: 22050),
      path: path,
    );
    if (mounted) setState(() => _merekam = true);
  }

  Future<void> _tulisCatatan() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.viewInsetsOf(ctx).bottom + MediaQuery.paddingOf(ctx).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Isian(
              'Catatan untuk wali',
              controller: _catatan,
              minLines: 3,
              autofocus: true,
              capitalization: TextCapitalization.sentences,
              hint: 'Panjang pendeknya sudah rapi.',
            ),
            const SizedBox(height: 16),
            Btn('Selesai', () => Navigator.pop(ctx)),
          ],
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final siap = widget.pembantu || _tajwid != null;
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _sampul(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: widget.pembantu ? _isiPembantu() : _isiUstadz(w),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + math.max(12, MediaQuery.paddingOf(context).bottom)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Tx.sub(siap ? 'Pilih nilai, langsung tersimpan' : 'Pilih tajwid dulu, lalu nilainya'),
                const SizedBox(height: 8),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, (kode, a, b)) in const [
                        ('ULANG', 'Ulang', 'belum bisa'),
                        ('CUKUP', 'Cukup', 'dibantu'),
                        ('LANCAR', 'Lancar', 'sendiri'),
                      ].indexed) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(child: _TombolNilai(a, b, siap ? () => _nilai(kode) : null)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _isiPembantu() => [
    Isian('Catatan untuk ustadz', controller: _catatan, minLines: 3, capitalization: TextCapitalization.sentences),
    const SizedBox(height: 12),
    const Tx.sub('Ustadz memeriksa dulu sebelum wali dikabari.'),
  ];

  List<Widget> _isiUstadz(Warna w) => [
    const Tx('Tajwid', weight: w6),
    const SizedBox(height: 8),
    PilihanTajwid(_tajwid, (t) => setState(() => _tajwid = t)),
    const SizedBox(height: 12),
    Row(
      children: [
        Expanded(
          child: Btn(
            'Catatan',
            _tulisCatatan,
            line: true,
            height: 48,
            icon: _catatan.text.trim().isEmpty ? null : Ikon.check,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Btn(
            _merekam
                ? 'Berhenti'
                : _audio == null
                ? 'Rekam'
                : 'Rekam ulang',
            _rekam,
            line: true,
            height: 48,
            icon: _merekam ? null : Ikon.mic,
            color: _merekam ? w.danger : null,
          ),
        ),
      ],
    ),
    if (_audio != null && !_merekam)
      Align(
        alignment: Alignment.centerRight,
        child: Tautan(
          'Bagikan rekaman',
          () => SharePlus.instance.share(ShareParams(files: [XFile(_audio!)], text: 'Rekaman ${widget.nama}')),
          rapat: true,
        ),
      ),
    const SizedBox(height: 4),
    SakelarBaris('Kabari wali lewat WA', _kabari, (v) => setState(() => _kabari = v)),
  ];

  Widget _sampul() {
    final j = _b.jilid;
    final c = j.onColor;
    return CoverPanel(
      jilid: j,
      atas: true,
      minHeight: 356,
      padding: const EdgeInsets.fromLTRB(0, 0, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IkonBtn(Ikon.back, 'Kembali', () => Navigator.pop(context), color: c),
              const Spacer(),
              if (!widget.pembantu) Tautan('Lewati', () => Navigator.pop(context, 'lewati'), color: c),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 12, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Tx(widget.nama, size: 28, weight: w8, color: c),
                if (!_b.ayat) ...[const SizedBox(height: 4), Tx(widget.terakhir, color: c)],
                if (_b.ayat) ..._isiAyat(j, c) else if (_b.lepas) ..._isiLepas(c) else ..._isiHalaman(c),
                // With a surah on the page, its frame opens the same list.
                if (!_b.ayat)
                  Center(
                    child: Tautan(
                      widget.pembantu ? 'Ganti jilid atau doa' : 'Ganti jilid atau materi',
                      _ganti,
                      color: c,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _isiHalaman(Color c) => [
    const SizedBox(height: 28),
    Pengatur('Halaman', _b.selesai, (v) => setState(() => _b = _b.rentang(v, v)), color: c),
    const SizedBox(height: 24),
  ];

  List<Widget> _isiLepas(Color c) => [
    const SizedBox(height: 36),
    Tx(KurikulumMateri.labelMetode(_b.metode), weight: w6, color: c),
    const SizedBox(height: 4),
    Tx(_b.materi, size: 40, weight: w8, color: c),
    const SizedBox(height: 24),
  ];

  List<Widget> _isiAyat(Jilid j, Color c) {
    final max = _b.maxAyat ?? 286;
    return [
      const SizedBox(height: 12),
      Semantics(
        button: true,
        label: 'Ganti jilid atau materi',
        child: InkWell(
          onTap: _ganti,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              border: Border.all(color: j.accent, width: 2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: j.accent),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Tx(_b.materi, size: 20, weight: w7, color: c),
                            ),
                            const SizedBox(width: 4),
                            QIcon(Ikon.down, size: 20, color: c),
                          ],
                        ),
                        Tx(
                          _b.metode == 'MURAJAAH'
                              ? 'Diulang, $max ayat'
                              : widget.terakhir.replaceFirst('Terakhir ${_b.materi} ', 'Terakhir '),
                          size: 14,
                          color: c,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.15,
                    child: Arab(namaSuratArab(_b.nomorSurat), size: 28, color: j.accent),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: Pengatur(
              'Dari ayat',
              _b.mulai,
              (v) => setState(() => _b = _b.rentang(v, math.max(v, _b.selesai))),
              max: max,
              color: c,
              size: 28,
              button: 48,
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Pengatur(
              'Sampai',
              _b.selesai,
              (v) => setState(() => _b = _b.rentang(math.min(v, _b.mulai), v)),
              max: max,
              color: c,
              size: 28,
              button: 48,
            ),
          ),
        ],
      ),
      if (_b.metode == 'TAHFIDZ_BARU') ...[
        const SizedBox(height: 12),
        SakelarBaris('Sudah hafal satu surat', _lulus, (v) {
          setState(() {
            _lulus = v;
            if (v) _b = _b.rentang(1, max);
          });
        }, onCover: c),
      ] else
        const SizedBox(height: 12),
    ];
  }
}

class PilihanTajwid extends StatelessWidget {
  final String? value;
  final ValueChanged<String> onChanged;
  const PilihanTajwid(this.value, this.onChanged, {super.key});

  @override
  Widget build(BuildContext context) =>
      PilihanBaris([for (final t in KurikulumMateri.nilaiTajwid) (t, t)], value, onChanged, tick: false);
}

class _TombolNilai extends StatelessWidget {
  final String nilai;
  final String arti;
  final VoidCallback? onTap;
  const _TombolNilai(this.nilai, this.arti, this.onTap);

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final off = onTap == null;
    return Semantics(
      button: true,
      enabled: !off,
      child: Material(
        color: off ? w.wash : w.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: off ? BorderSide.none : BorderSide(color: w.ink, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  child: Tx(nilai, size: 20, weight: w7, color: off ? w.sub : w.ink),
                ),
                FittedBox(child: Tx(arti, size: 14, color: w.sub)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Correcting a setoran. Ends with a [HasilSimak], or 'hapus'.
class PerbaikiPage extends StatefulWidget {
  final String nama;
  final Map<String, Object?> setoran;

  /// A note from a senior santri that was not approved yet.
  final bool draf;

  const PerbaikiPage({super.key, required this.nama, required this.setoran, this.draf = false});

  @override
  State<PerbaikiPage> createState() => _PerbaikiPageState();
}

class _PerbaikiPageState extends State<PerbaikiPage> {
  late Bacaan _b = Bacaan.dariSetoran(widget.setoran);
  late String _nilai = widget.setoran['nilai_kelancaran'] as String;
  late String _tajwid = widget.setoran['nilai_tajwid'] as String;
  late bool _lulus = widget.setoran['is_lulus_tasmi'] == 1;
  late final _catatan = TextEditingController(text: widget.setoran['catatan_ustadz'] as String? ?? '');

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _hapus() async {
    final yes = await tanyakan(
      context,
      'Hapus setoran ini?',
      widget.draf
          ? 'Catatan ini tidak jadi masuk rapor.'
          : 'Rapor dan hafalan ${widget.nama} dihitung ulang tanpa setoran ini.',
      'Hapus',
    );
    if (yes && mounted) Navigator.pop(context, 'hapus');
  }

  @override
  Widget build(BuildContext context) {
    final max = _b.maxAyat;
    return Halaman(
      title: 'Perbaiki setoran',
      actions: [
        Btn(
          'Simpan perubahan',
          () => Navigator.pop(
            context,
            HasilSimak(_b, lulus: _lulus, nilai: _nilai, tajwid: _tajwid, catatan: _catatan.text.trim()),
          ),
        ),
      ],
      children: [
        Row(
          children: [
            BookCover(_b.jilid, width: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Tx(widget.nama, size: 20, weight: w6),
                  Tx.sub(
                    [
                      if (_b.ayat || _b.lepas) _b.materi,
                      hariRelatif(widget.setoran['tanggal_waktu'], jam: true),
                    ].join(', '),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (_b.ayat)
          Row(
            children: [
              Expanded(
                child: Pengatur(
                  'Dari ayat',
                  _b.mulai,
                  (v) => setState(() => _b = _b.rentang(v, math.max(v, _b.selesai))),
                  max: max,
                  size: 28,
                  button: 48,
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Pengatur(
                  'Sampai',
                  _b.selesai,
                  (v) => setState(() => _b = _b.rentang(math.min(v, _b.mulai), v)),
                  max: max,
                  size: 28,
                  button: 48,
                ),
              ),
            ],
          )
        else if (!_b.lepas)
          Pengatur('Halaman', _b.selesai, (v) => setState(() => _b = _b.rentang(v, v)), size: 40, button: 48),
        if (_b.metode == 'TAHFIDZ_BARU') ...[
          const SizedBox(height: 16),
          SakelarBaris('Sudah hafal satu surat', _lulus, (v) => setState(() => _lulus = v)),
        ],
        const SizedBox(height: 24),
        const Tx('Kelancaran', weight: w6),
        const SizedBox(height: 8),
        PilihanBaris(
          const [('ULANG', 'Ulang'), ('CUKUP', 'Cukup'), ('LANCAR', 'Lancar')],
          _nilai,
          (v) => setState(() => _nilai = v),
        ),
        const SizedBox(height: 20),
        const Tx('Tajwid', weight: w6),
        const SizedBox(height: 8),
        PilihanTajwid(_tajwid, (v) => setState(() => _tajwid = v)),
        const SizedBox(height: 20),
        Isian('Catatan', controller: _catatan, minLines: 2, capitalization: TextCapitalization.sentences),
        const SizedBox(height: 20),
        Center(child: Tautan('Hapus setoran ini', _hapus, color: context.w.danger)),
      ],
    );
  }
}
