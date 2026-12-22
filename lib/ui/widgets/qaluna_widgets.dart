import 'package:flutter/material.dart';
import '../../data/mushaf.dart';
import '../../data/surah_arab.dart';
import '../../data/surah_lookup.dart';
import '../../theme/warna.dart';
import 'account_privacy_sheet.dart';
import 'jilid_widgets.dart';
import 'kit.dart';

export 'form_helpers.dart';
export 'jilid_widgets.dart';
export 'kit.dart';
export '../../theme/warna.dart';

/// Initials on a quiet circle.
class InisialBulat extends StatelessWidget {
  final String? nama;
  const InisialBulat(this.nama, {super.key});

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: 20,
        backgroundColor: context.w.wash,
        child: inisial(nama).isEmpty
            ? QIcon(Ikon.people, size: 20, color: context.w.ink)
            : MediaQuery.withNoTextScaling(child: Tx(inisial(nama), size: 14, weight: w7, color: context.w.ink)),
      );
}

/// The account button of every home page.
class AccountMenu extends StatelessWidget {
  final String? nama;
  final VoidCallback? onRefresh;
  final VoidCallback onLogout;

  const AccountMenu({super.key, required this.nama, this.onRefresh, required this.onLogout});

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        child: PopupMenuButton<VoidCallback>(
        tooltip: 'Akun',
        padding: EdgeInsets.zero,
        onSelected: (run) => run(),
        itemBuilder: (_) => [
          if (onRefresh != null) PopupMenuItem(value: onRefresh, child: const Text('Muat ulang')),
          PopupMenuItem(
            value: () => showAccountPrivacySheet(context, onLogout: onLogout),
            child: const Text('Akun dan privasi'),
          ),
          PopupMenuItem(value: onLogout, child: const Text('Keluar')),
        ],
        child: SizedBox.square(dimension: 48, child: Center(child: InisialBulat(nama))),
        ),
      );
}

/// What a santri reads in one setoran.
class MateriSelection {
  final String metodeBacaan;
  final int? nomorSurat;
  final String suratAtauJilid;

  /// Page of the mushaf, when reading is counted in pages.
  final int? halaman;

  /// Go on from the last setoran of this method.
  final bool lanjut;

  const MateriSelection({
    required this.metodeBacaan,
    this.nomorSurat,
    required this.suratAtauJilid,
    this.halaman,
    this.lanjut = false,
  });
}

Future<MateriSelection?> showMateriPickerSheet(BuildContext context, {required String initialMetode, Map<String, String> lanjutan = const {}}) =>
    buka<MateriSelection>(context, _MateriPickerSheet(initialMetode: initialMetode, lanjutan: lanjutan));

class _MateriPickerSheet extends StatefulWidget {
  final String initialMetode;

  /// Per method, where the santri goes on: "Halaman 45".
  final Map<String, String> lanjutan;
  const _MateriPickerSheet({required this.initialMetode, required this.lanjutan});

  @override
  State<_MateriPickerSheet> createState() => _MateriPickerSheetState();
}

class _MateriPickerSheetState extends State<_MateriPickerSheet> {
  late String _metode;
  String _search = '';
  bool _perSurat = false;
  final _aktif = GlobalKey();

  @override
  void initState() {
    super.initState();
    _metode = widget.initialMetode;
    // The open method may be further along the row.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _aktif.currentContext;
      if (c != null) Scrollable.ensureVisible(c, alignment: 0.5);
    });
  }

  void _pilih(String materi, [int? nomor]) =>
      Navigator.pop(context, MateriSelection(metodeBacaan: _metode, nomorSurat: nomor, suratAtauJilid: materi));

  @override
  Widget build(BuildContext context) {
    final q = _search.trim().toLowerCase();
    final quran = KurikulumMateri.isQuranAyatBased(_metode);
    final tadarus = _metode == 'TADARUS_ALQURAN';
    final perHalaman = tadarus && !_perSurat;
    final lanjut = q.isEmpty ? widget.lanjutan[_metode] : null;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BilahKembali('Ganti jilid atau materi'),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              children: [
                for (final m in KurikulumMateri.semuaMetodeSetoran)
                  Padding(
                    key: m == widget.initialMetode ? _aktif : null,
                    padding: const EdgeInsets.only(right: 8),
                    child: Pilihan(KurikulumMateri.labelMetode(m), m == _metode, () => setState(() => _metode = m)),
                  ),
              ],
            ),
          ),
          if (tadarus)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: PilihanBaris(
                const [('halaman', 'Per halaman'), ('surat', 'Per surat')],
                _perSurat ? 'surat' : 'halaman',
                (v) => setState(() => _perSurat = v == 'surat'),
              ),
            ),
          if (quran)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: TextField(
                decoration: InputDecoration(
                    hintText: perHalaman ? 'Ketik nomor halaman, 1 sampai 604' : 'Cari nama atau nomor surat'),
                onChanged: (v) => setState(() => _search = v),
              ),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: perHalaman
                  ? _mushaf(q, lanjut)
                  : quran
                  ? [
                      if (lanjut != null) _barisLanjut(lanjut),
                      for (final s in SurahLookup.all)
                        if (q.isEmpty || s.nama.toLowerCase().contains(q) || '${s.nomor}' == q)
                          RuledRow(
                            leading: SizedBox(
                              width: MediaQuery.textScalerOf(context).scale(32),
                              child: Tx('${s.nomor}', weight: w7),
                            ),
                            title: s.nama,
                            subtitle: '${s.jumlahAyat} ayat, juz ${s.juzAwal}'
                                '${s.juzAkhir > s.juzAwal ? '-${s.juzAkhir}' : ''}, hal. ${Mushaf.halamanAyat(s.nomor, 1)}',
                            trailing: Arab(namaSuratArab(s.nomor)),
                            padding: 8,
                            onTap: () => _pilih(s.nama, s.nomor),
                          ),
                    ]
                  : switch (_metode) {
                      'DOA_HARIAN' => _daftar(KurikulumMateri.daftarDoaHarian),
                      'HADITS' => _daftar(KurikulumMateri.daftarHadits),
                      'PRAKTIK_IBADAH' => _daftar(KurikulumMateri.daftarPraktikIbadah),
                      _ => [
                          if (lanjut != null) _barisLanjut(lanjut),
                          for (final j in Jilid.iqro)
                            RuledRow(
                              leading: BookCover(j),
                              title: '${KurikulumMateri.labelMetode(_metode)} jilid ${j.mark}',
                              padding: 8,
                              onTap: () => _pilih('${KurikulumMateri.labelMetode(_metode)} Jilid ${j.mark}'),
                            ),
                        ],
                    },
            ),
          ),
        ],
      ),
    );
  }

  Widget _barisLanjut(String teks) => RuledRow(
        title: 'Lanjutkan',
        subtitle: teks,
        onTap: () => Navigator.pop(
            context, MateriSelection(metodeBacaan: _metode, suratAtauJilid: teks, lanjut: true)),
      );

  /// The mushaf by page: the page that was typed, or the start of each juz.
  List<Widget> _mushaf(String q, String? lanjut) {
    final n = int.tryParse(q);
    Widget baris(int halaman, String judul, ({SurahMeta surat, int ayat}) awal, String awalan) => RuledRow(
          leading: BookCover(Jilid.fromLevel('Juz ${Mushaf.juzHalaman(halaman)}')),
          title: judul,
          subtitle: '$awalan${awal.surat.nama} ${awal.ayat}',
          padding: 8,
          onTap: () => Navigator.pop(
              context, MateriSelection(metodeBacaan: _metode, suratAtauJilid: "Al-Qur'an", halaman: halaman)),
        );
    if (q.isNotEmpty) {
      return [
        if (n != null && n >= 1 && n <= Mushaf.jumlahHalaman)
          baris(n, 'Halaman $n', Mushaf.awalHalaman(n), 'Mulai ')
        else
          const Tx.sub('Halaman mushaf 1 sampai 604. Untuk mencari nama surat, pilih Per surat.'),
      ];
    }
    return [
      if (lanjut != null) _barisLanjut(lanjut),
      for (var j = 1; j <= 30; j++)
        baris(Mushaf.halamanJuz(j), 'Juz $j', Mushaf.awalJuz(j), 'Hal. ${Mushaf.halamanJuz(j)}, '),
      const SizedBox(height: 12),
      const Tx.sub('Nomor halaman mengikuti mushaf 604 halaman (Madinah, 15 baris). '
          'Kalau mushaf santri berbeda, pilih Per surat.'),
    ];
  }

  List<Widget> _daftar(List<String> isi) => [for (final x in isi) RuledRow(title: x, onTap: () => _pilih(x))];
}

/// Name of a surah in Arabic.
class Arab extends StatelessWidget {
  final String text;
  final double size;
  final Color? color;
  const Arab(this.text, {super.key, this.size = 20, this.color});

  @override
  Widget build(BuildContext context) => Text(
        text,
        textDirection: TextDirection.rtl,
        locale: const Locale('ar'),
        style: TextStyle(fontFamily: 'NotoSansArabic', fontSize: size, height: 1.8, fontWeight: FontWeight.w700, color: color),
      );
}
