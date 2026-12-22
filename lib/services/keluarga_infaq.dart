import 'qris_service.dart';
import 'wa_service.dart';

/// Bills of one family: children who share a parent's WhatsApp number.
class KeluargaInfaq {
  final String namaWali;
  final String? noWa;

  /// All bills of the family, any month.
  final List<Map<String, Object?>> tagihan;

  const KeluargaInfaq(this.namaWali, this.noWa, this.tagihan);

  /// One entry per family. Families that still owe [bulanIni] come first.
  static List<KeluargaInfaq> kelompokkan(List<Map<String, Object?>> tagihan, String bulanIni) {
    final map = <Object, List<Map<String, Object?>>>{};
    for (final t in tagihan) {
      final wa = t['no_wa_wali'] as String? ?? '';
      map.putIfAbsent(wa.isNotEmpty ? wa : 'santri-${t['santri_id']}', () => []).add(t);
    }
    final out = [
      for (final l in map.values) KeluargaInfaq(l.first['nama_wali'] as String, l.first['no_wa_wali'] as String?, l),
    ];
    int urut(KeluargaInfaq k) => k.terbuka(bulanIni).isNotEmpty ? 0 : (k.belumLunas.isNotEmpty ? 1 : 2);
    return out
      ..sort((a, b) {
        final u = urut(a).compareTo(urut(b));
        return u != 0 ? u : a.namaWali.toLowerCase().compareTo(b.namaWali.toLowerCase());
      });
  }

  List<String> get anak => {for (final t in tagihan) t['nama_santri'] as String}.toList();

  List<Map<String, Object?>> bulan(String ym) => tagihan.where((t) => t['periode_bulan'] == ym).toList();

  List<Map<String, Object?>> terbuka(String ym) =>
      bulan(ym).where((t) => t['status_pembayaran'] != 'LUNAS').toList();

  List<Map<String, Object?>> get belumLunas => tagihan.where((t) => t['status_pembayaran'] != 'LUNAS').toList();

  /// Months that are not fully paid, oldest first.
  List<String> get bulanBelumLunas => ({for (final t in belumLunas) t['periode_bulan'] as String}.toList())..sort();

  /// null without bills, true when every bill of the month is paid.
  bool? lunas(String ym) {
    final b = bulan(ym);
    return b.isEmpty ? null : b.every((t) => t['status_pembayaran'] == 'LUNAS');
  }

  /// The unique code at the end of the amount to transfer.
  static int kode(List<Map<String, Object?>> terbuka) {
    if (terbuka.isEmpty) return 0;
    final grup = terbuka.first['grup_bayar_kode'] as int?;
    if (grup != null && terbuka.length > 1) return grup;
    return (terbuka.first['nominal_qris_unik'] as int) - (terbuka.first['nominal_pokok'] as int);
  }

  /// Same rule as the transfer matcher: siblings in one group share one code.
  static bool satuTransfer(List<Map<String, Object?>> terbuka) =>
      terbuka.length < 2 ||
      (terbuka.first['grup_bayar_kode'] != null &&
          terbuka.every((t) => t['grup_bayar_kode'] == terbuka.first['grup_bayar_kode']));

  static int total(List<Map<String, Object?>> terbuka) {
    if (terbuka.isEmpty) return 0;
    if (!satuTransfer(terbuka)) return terbuka.fold(0, (n, t) => n + (t['nominal_qris_unik'] as int));
    return terbuka.fold(0, (n, t) => n + (t['nominal_pokok'] as int)) + kode(terbuka);
  }

  /// One message for everything this family still owes.
  String pesan(String namaTpq, {String? template}) => [
        for (final ym in bulanBelumLunas)
          if (terbuka(ym) case final b)
            if (b.length > 1 && satuTransfer(b))
              WaService.buildCombinedFamilyInfaqMessage(
                namaTpq: namaTpq,
                namaWali: namaWali,
                periodeBulan: ym,
                items: [
                  for (final t in b)
                    (
                      namaSantri: t['nama_santri'] as String,
                      nominalPokokFormatted: QrisService.formatRupiah(t['nominal_pokok'] as int),
                    ),
                ],
                totalNominalUnikFormatted: QrisService.formatRupiah(total(b)),
              )
            else
              for (final t in b)
                WaService.buildInfaqMessage(
                  namaTpq: namaTpq,
                  namaSantri: t['nama_santri'] as String,
                  periodeBulan: ym,
                  nominalUnikFormatted: QrisService.formatRupiah(t['nominal_qris_unik'] as int),
                  customTemplate: template,
                ),
      ].join('\n\n');
}
