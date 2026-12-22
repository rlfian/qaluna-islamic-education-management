import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/mushaf.dart';
import '../../data/surah_lookup.dart';
import '../../theme/tpq_tokens.dart';
import '../../theme/warna.dart';
import 'kit.dart';

/// The book a santri is reading. Its cover colour is QALUNA's colour system:
/// one colour per jilid, always next to the number so colour is never alone.
class Jilid {
  /// 'j1'..'j6', 'quran' or 'lain'.
  final String key;

  /// Short text printed on the cover.
  final String mark;
  final String label;
  final Color color;
  final Color onColor;

  const Jilid._(this.key, this.mark, this.label, this.color, [this.onColor = Colors.white]);

  static const List<Jilid> iqro = [
    Jilid._('j1', '1', 'Jilid 1', Color(0xFFC73E22)),
    Jilid._('j2', '2', 'Jilid 2', Color(0xFFF0A81C), TPQTokens.textDark),
    Jilid._('j3', '3', 'Jilid 3', Color(0xFF1E7F48)),
    Jilid._('j4', '4', 'Jilid 4', Color(0xFF1D5FB8)),
    Jilid._('j5', '5', 'Jilid 5', Color(0xFF7B3FA0)),
    Jilid._('j6', '6', 'Jilid 6', Color(0xFF80461F)),
  ];
  static const quran = Jilid._('quran', "Qur'an", "Al-Qur'an", TPQTokens.brandEmeraldDeep);
  static final juz30 = Jilid.fromLevel('Juz 30');
  static const lain = Jilid._('lain', 'Lain', 'Lainnya', Color(0xFF4F5E57));

  static const List<Jilid> all = [...iqro, quran, lain];

  /// `level_bacaan` is free text ("Iqro Jilid 4", "Juz 30", "Al-Qur'an Juz 30").
  factory Jilid.fromLevel(String? level) {
    final text = (level ?? '').toLowerCase();
    final juz = RegExp(r'juz\D{0,3}(\d{1,2})').firstMatch(text)?.group(1);
    if (juz != null) return Jilid._('quran', juz, 'Juz $juz', quran.color);
    if (text.contains('qur') || text.contains('tahfi') || text.contains('tadarus')) return quran;
    final n = int.tryParse(RegExp(r'\d+').firstMatch(text)?.group(0) ?? '');
    return n != null && n >= 1 && n <= iqro.length ? iqro[n - 1] : lain;
  }

  /// The book one setoran was read from.
  factory Jilid.dariSetoran(Map<String, Object?> r) {
    final mulai = r['ayat_mulai'] as int? ?? 1;
    if (KurikulumMateri.perHalamanMushaf(r)) return Jilid.fromLevel('Juz ${Mushaf.juzHalaman(mulai)}');
    if (!KurikulumMateri.perAyat(r)) return Jilid.fromLevel(r['surat_atau_jilid'] as String?);
    return Jilid.fromLevel('Juz ${Mushaf.juzAyat(r['nomor_surat'] as int? ?? 114, mulai)}');
  }

  Color get accent => key == 'quran' ? TPQTokens.brandGoldFab : onColor;

  /// Yellow is too close to white, so that book gets a darker edge.
  Border? get edge => key == 'j2' ? Border.all(color: const Color(0xFF8A5A00)) : null;
}

/// "LANCAR" as stored -> "Lancar" as read.
String sentenceCase(Object? value) {
  final s = (value as String? ?? '').replaceAll('_', ' ').toLowerCase();
  return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

const namaHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Ahad'];
const namaBulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', //
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

String tanggalIndo(DateTime d) => '${namaHari[d.weekday - 1]}, ${d.day} ${namaBulan[d.month - 1]}';

/// Day name in three letters.
String hariPendek(String hari) => hari == 'Ahad' ? 'Ahd' : hari.substring(0, 3);

/// Where the next lesson starts, from the last setoran: "Lanjut halaman 15".
String lanjutan(Map<String, Object?>? setoran) {
  if (setoran == null) return 'Belum pernah setoran';
  final materi = setoran['surat_atau_jilid'] as String? ?? '';
  final metode = setoran['metode_bacaan'] as String? ?? '';
  final selesai = setoran['ayat_selesai'] as int?;
  if (selesai == null || KurikulumMateri.isMateriLepas(metode)) return 'Terakhir $materi';
  final ulang = setoran['nilai_kelancaran'] == 'ULANG';
  if (KurikulumMateri.perHalamanMushaf(setoran)) {
    if (ulang) return 'Ulangi ${_halamanJuz(setoran['ayat_mulai'] as int? ?? selesai)}';
    return selesai >= Mushaf.jumlahHalaman ? 'Khatam 30 juz' : 'Lanjut ${_halamanJuz(selesai + 1)}';
  }
  if (!KurikulumMateri.perAyat(setoran)) {
    return ulang ? 'Ulangi halaman $selesai' : 'Lanjut halaman ${selesai + 1}';
  }
  if (ulang) return 'Ulangi $materi ayat ${setoran['ayat_mulai'] ?? 1}';
  final jumlah = SurahLookup.byNomor(setoran['nomor_surat'] as int? ?? 0)?.jumlahAyat;
  return jumlah != null && selesai >= jumlah ? '$materi sudah selesai' : 'Lanjut $materi ayat ${selesai + 1}';
}

String _halamanJuz(int halaman) => 'halaman $halaman, juz ${Mushaf.juzHalaman(halaman)}';

/// "Jilid 2, halaman 19": the book and where it continues.
String jilidDanLanjutan(Object? level, Map<String, Object?>? setoran) {
  final j = Jilid.fromLevel(level as String?);
  if (setoran == null) return levelRapi(level);
  final l = lanjutan(setoran).replaceFirst('Lanjut ', '');
  if (KurikulumMateri.perHalamanMushaf(setoran)) return "Al-Qur'an, ${l.startsWith('Ulangi') ? l.toLowerCase() : l}";
  return '${j.key == 'lain' ? levelRapi(level) : j.label}, ${l.startsWith('Ulangi') ? l.toLowerCase() : l}';
}

/// What one setoran covered: "Halaman 14", "An-Naba ayat 6 sampai 10".
String isiSetoran(Map<String, Object?> r) {
  final metode = r['metode_bacaan'] as String? ?? '';
  final materi = r['surat_atau_jilid'] as String? ?? '';
  final a = r['ayat_mulai'] as int?, b = r['ayat_selesai'] as int?;
  if (b == null || KurikulumMateri.isMateriLepas(metode)) return materi;
  final rentang = a == null || a == b ? '$b' : '$a sampai $b';
  if (KurikulumMateri.perHalamanMushaf(r)) return "Al-Qur'an halaman $rentang";
  return KurikulumMateri.perAyat(r) ? '$materi ayat $rentang' : 'Halaman $rentang';
}

class BookCover extends StatelessWidget {
  final Jilid jilid;
  final double width;

  /// Small text above the number, on large covers.
  final String? caption;

  const BookCover(this.jilid, {super.key, this.width = 36, this.caption});

  @override
  Widget build(BuildContext context) {
    final gelap = context.w.isDark;
    final big = width >= 72;
    final spine = math.max(4.0, width * 0.11);
    final radius = BorderRadius.horizontal(left: const Radius.circular(2), right: Radius.circular(big ? 8 : 4));
    final size = width >= 110
        ? 72.0
        : big
            ? 40.0
            : width >= 44
                ? 20.0
                : 16.0;
    return Semantics(
      label: jilid.label,
      excludeSemantics: true,
      child: Container(
        width: width,
        height: (width * 4 / 3).roundToDouble(),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: jilid.color, borderRadius: radius),
        foregroundDecoration: BoxDecoration(
          border: gelap ? Border.all(color: context.w.ink) : jilid.edge,
          borderRadius: radius,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(color: const Color(0x2E000000), child: SizedBox(width: spine)),
            Expanded(
              child: Container(
                margin: jilid.key == 'quran' ? const EdgeInsets.all(3) : null,
                padding: const EdgeInsets.all(2),
                decoration: jilid.key == 'quran'
                    ? BoxDecoration(
                        border: Border.all(color: jilid.accent, width: big ? 2 : 1),
                        borderRadius: BorderRadius.circular(2),
                      )
                    : null,
                child: MediaQuery.withNoTextScaling(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (big && caption != null)
                        FittedBox(child: Tx(caption!, size: 14, weight: w6, color: jilid.onColor)),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Tx(jilid.mark, size: size, weight: w8, color: jilid.accent),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How many santri are at each jilid, drawn as books on a shelf.
class SantriShelf extends StatelessWidget {
  final List<Jilid> santri;
  final ValueChanged<Jilid> onTap;

  const SantriShelf({super.key, required this.santri, required this.onTap});

  static const _tinggiKosong = {'j1': 108, 'j2': 124, 'j3': 96, 'j4': 136, 'j5': 112, 'j6': 128, 'quran': 160};

  @override
  Widget build(BuildContext context) {
    final count = <String, int>{};
    for (final j in santri) {
      count[j.key] = (count[j.key] ?? 0) + 1;
    }
    // The last book says "30" unless santri there read other juz.
    final juz = {for (final j in santri) if (j.key == 'quran') j.mark};
    final terakhir = juz.isEmpty ? Jilid.juz30 : (juz.length == 1 ? santri.firstWhere((j) => j.key == 'quran') : Jilid.quran);
    final books = [
      for (final j in Jilid.all)
        if (j.key != 'lain' || count.containsKey('lain')) j.key == 'quran' ? terakhir : j,
    ];
    final most = count.values.fold(1, (a, b) => a > b ? a : b);
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.w.ink, width: 4))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, j) in books.indexed) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(child: _book(context, j, count[j.key] ?? 0, most)),
          ],
        ],
      ),
    );
  }

  Widget _book(BuildContext context, Jilid j, int n, int most) {
    final w = context.w;
    final empty = n == 0;
    final semuaKosong = santri.isEmpty;
    final skala = MediaQuery.textScalerOf(context).scale(20) / 20;
    return Semantics(
      button: !empty,
      label: '${j.label}, $n santri',
      excludeSemantics: true,
      child: InkWell(
        onTap: empty ? null : () => onTap(j),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!semuaKosong) ...[
              Tx('$n', weight: w7, color: empty ? w.sub : null),
              const SizedBox(height: 2),
            ],
            Container(
              // The number on the spine grows with the reader's text size.
              height: semuaKosong ? _tinggiKosong[j.key]!.toDouble() : 20 * (skala - 1) + 56 + 86 * n / most,
              width: double.infinity,
              decoration: BoxDecoration(
                color: empty ? null : j.color,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                border: empty
                    ? Border.all(color: w.ctl)
                    : w.isDark
                        ? Border.all(color: w.ink)
                        : j.edge,
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(height: 3, color: empty ? null : j.accent.withValues(alpha: 0.7)),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(3, 0, 3, 8),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Tx(
                        j.mark,
                        size: j.mark.length > 2 ? 14 : 20,
                        weight: empty ? w7 : w8,
                        color: empty ? w.sub : j.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A full-width panel that looks like the cover of [jilid], spine on the left.
class CoverPanel extends StatelessWidget {
  final Jilid jilid;
  final EdgeInsets padding;
  final double minHeight;

  /// The panel is the top of the page, so it also colours the status bar.
  final bool atas;
  final Widget child;

  const CoverPanel({
    super.key,
    required this.jilid,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.minHeight = 0,
    this.atas = false,
  });

  @override
  Widget build(BuildContext context) {
    final top = atas ? MediaQuery.paddingOf(context).top : 0.0;
    final panel = Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: minHeight + top),
      decoration: BoxDecoration(
        color: jilid.color,
        border: const Border(left: BorderSide(color: Color(0x2E000000), width: 20)),
      ),
      padding: padding.copyWith(top: padding.top + top),
      child: Material(
        type: MaterialType.transparency,
        child: DefaultTextStyle.merge(style: TextStyle(color: jilid.onColor), child: child),
      ),
    );
    return atas ? AnnotatedRegion<SystemUiOverlayStyle>(value: gayaStatus(jilid.color), child: panel) : panel;
  }
}

/// One line of a ruled list: what it is, a detail, and where a tap goes.
class RuledRow extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final bool urgent;
  final VoidCallback? onTap;

  /// Replaces the arrow of a tappable row.
  final Widget? trailing;
  final double padding;

  const RuledRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.urgent = false,
    this.onTap,
    this.trailing,
    this.padding = 12,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: EdgeInsets.symmetric(vertical: padding),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: w.line))),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Tx(title, weight: w6),
                  if (subtitle != null && subtitle!.isNotEmpty) Tx(subtitle!, color: urgent ? w.danger : w.sub),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 12),
              trailing!,
            ] else if (onTap != null) ...[
              const SizedBox(width: 12),
              QIcon(Ikon.next, size: 20, color: w.sub),
            ],
          ],
        ),
      ),
    );
  }
}

/// Bottom navigation; a bookmark ribbon marks the open page.
class QalunaNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<({Ikon icon, String label, int badge})> items;

  const QalunaNavBar({super.key, required this.currentIndex, required this.onTap, required this.items});

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Material(
      color: w.paper,
      child: Container(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: w.line))),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SafeArea(
          top: false,
          child: Row(
            children: [for (final (i, item) in items.indexed) Expanded(child: _tab(context, w, i, item))],
          ),
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, Warna w, int i, ({Ikon icon, String label, int badge}) item) {
    final on = i == currentIndex;
    return Semantics(
      button: true,
      selected: on,
      child: InkWell(
        onTap: () {
          // A message about the last page would cover the buttons of the next one.
          ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
          onTap(i);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: 40,
              height: 44,
              padding: const EdgeInsets.only(top: 7),
              decoration: ShapeDecoration(color: w.brand.withValues(alpha: on ? 1 : 0), shape: const _RibbonBorder()),
              alignment: Alignment.topCenter,
              child: Badge(
                isLabelVisible: item.badge > 0,
                backgroundColor: on ? w.paper : w.danger,
                textColor: on ? w.ink : w.paper,
                label: Text('${item.badge}'),
                child: QIcon(item.icon, color: on ? w.paper : w.sub),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Tx(item.label, size: 14, weight: on ? w7 : w5, color: on ? w.brand : w.sub),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _RibbonBorder extends ShapeBorder {
  const _RibbonBorder();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()
    ..moveTo(rect.left, rect.top)
    ..lineTo(rect.right, rect.top)
    ..lineTo(rect.right, rect.bottom)
    ..lineTo(rect.center.dx, rect.bottom - 7)
    ..lineTo(rect.left, rect.bottom)
    ..close();

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

/// Free-text level as shown in a sentence: "Iqro jilid 4".
String levelRapi(Object? level) => (level as String? ?? '').replaceAll('Jilid', 'jilid').trim();

/// Where the last setoran ended: "halaman 14" or "An-Naba ayat 10".
String posisi(Map<String, Object?>? setoran, {String awalan = ''}) {
  final selesai = setoran?['ayat_selesai'] as int?;
  if (setoran == null || selesai == null) return '';
  if (KurikulumMateri.isMateriLepas(setoran['metode_bacaan'] as String? ?? '')) return '$awalan${setoran['surat_atau_jilid']}';
  if (KurikulumMateri.perHalamanMushaf(setoran)) return '$awalan${_halamanJuz(selesai)}';
  return KurikulumMateri.perAyat(setoran)
      ? '$awalan${setoran['surat_atau_jilid']} ayat $selesai'
      : '${awalan}halaman $selesai';
}

/// "Hari ini", "Kemarin", "Senin" within a week, then the date.
String hariRelatif(Object? iso, {bool jam = false}) {
  final t = DateTime.tryParse(iso as String? ?? '');
  if (t == null) return '';
  final now = DateTime.now();
  final beda = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(t.year, t.month, t.day)).inDays;
  final hari = switch (beda) {
    0 => 'Hari ini',
    1 => 'Kemarin',
    > 1 && < 7 => namaHari[t.weekday - 1],
    _ => '${t.day} ${namaBulan[t.month - 1]}',
  };
  return jam ? '$hari, ${'${t.hour}'.padLeft(2, '0')}.${'${t.minute}'.padLeft(2, '0')}' : hari;
}

/// The big number at the right of a cover.
class TandaJilid extends StatelessWidget {
  final Jilid jilid;
  final double size;
  const TandaJilid(this.jilid, {super.key, this.size = 72});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: jilid.mark.length > 2 ? size * 1.5 : null,
        height: size * 1.05,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            jilid.mark,
            semanticsLabel: jilid.label,
            style: TextStyle(fontSize: size, height: 1, fontWeight: FontWeight.w800, color: jilid.accent),
          ),
        ),
      );
}

/// Pick a reading level by its book cover.
class PilihJilid extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  /// Name printed on the books, such as Iqro or Ummi.
  final String buku;

  const PilihJilid({super.key, required this.value, required this.onChanged, this.buku = 'Iqro'});

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final kini = Jilid.fromLevel(value);
    // Juz 30 is memorised from An-Nas; the other book is read from page 1.
    bool dipilih(Jilid j) => j.key == kini.key && (j.key != 'quran' || (j.mark == '30') == (kini.mark == '30'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, box) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final j in [...Jilid.iqro, Jilid.juz30, Jilid.quran])
                Semantics(
                  button: true,
                  selected: dipilih(j),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onChanged(j.key == 'quran' ? j.label : '$buku ${j.label}'),
                    child: Container(
                      width: ((box.maxWidth - 24) / 4).floorToDouble(),
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: dipilih(j) ? w.ink : w.ctl, width: dipilih(j) ? 2 : 1),
                      ),
                      child: BookCover(j),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Tx('Dipilih: ${levelRapi(value)}', weight: w6),
        if (kini.key == 'quran')
          Tx.sub(kini.mark == '30'
              ? 'Hafalan surat pendek, mulai dari An-Nas.'
              : "Membaca Al-Qur'an 30 juz. Halamannya diatur saat menyimak."),
      ],
    );
  }
}
