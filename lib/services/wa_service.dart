import 'package:url_launcher/url_launcher.dart';

class WaService {
  /// Normalizes Indonesian phone numbers (0812..., +62 812-..., 628...) to canonical `628...`.
  /// Returns null if empty or invalid.
  static String? normalizeWaNumber(String? raw) {
    if (raw == null) return null;
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    String normalized;
    if (digits.startsWith('0')) {
      normalized = '62${digits.substring(1)}';
    } else if (digits.startsWith('62')) {
      normalized = digits;
    } else if (digits.startsWith('8')) {
      normalized = '62$digits';
    } else {
      return null;
    }
    if (normalized.length < 10 || normalized.length > 15) return null;
    return normalized;
  }

  static String formatWaDisplay(String? normalized) {
    if (normalized == null || normalized.isEmpty) return '-';
    return '+$normalized';
  }

  static String buildSetoranMessage({
    required String namaTpq,
    required String namaSantri,
    required String materi,
    required String nilai,
    required String catatan,
    String? customTemplate,
    String? linkRaporWeb,
  }) {
    final defaultTpl =
        "Assalamu'alaikum Ayah/Bunda, laporan mengaji *{nama_santri}* hari ini di $namaTpq:\n"
        "- Materi: {materi}\n"
        "- Nilai: {nilai}\n"
        "- Catatan Ustadz: {catatan}";
    final tpl = (customTemplate != null && customTemplate.trim().isNotEmpty)
        ? customTemplate
        : defaultTpl;
    var msg = tpl
        .replaceAll('{nama_santri}', namaSantri)
        .replaceAll('{materi}', materi)
        .replaceAll('{nilai}', nilai)
        .replaceAll('{catatan}', catatan.isEmpty ? '-' : catatan)
        .replaceAll('{nominal_unik}', '-');
    if (linkRaporWeb != null && linkRaporWeb.isNotEmpty) {
      msg = '$msg\n\nRapor Digital: $linkRaporWeb';
    }
    return msg;
  }

  static String buildInfaqMessage({
    required String namaTpq,
    required String namaSantri,
    required String periodeBulan,
    required String nominalUnikFormatted,
    String? customTemplate,
  }) {
    final defaultTpl =
        "Assalamu'alaikum Ayah/Bunda, pengingat Infaq Syahriah $namaTpq periode $periodeBulan untuk *{nama_santri}*:\n"
        "Mohon transfer tepat sesuai kode unik: *{nominal_unik}* agar langsung terverifikasi otomatis.";
    final tpl = (customTemplate != null && customTemplate.trim().isNotEmpty)
        ? customTemplate
        : defaultTpl;
    return tpl
        .replaceAll('{nama_santri}', namaSantri)
        .replaceAll('{materi}', 'Infaq $periodeBulan')
        .replaceAll('{nilai}', '-')
        .replaceAll('{catatan}', 'Periode $periodeBulan')
        .replaceAll('{nominal_unik}', nominalUnikFormatted);
  }

  static String buildCombinedFamilyInfaqMessage({
    required String namaTpq,
    required String namaWali,
    required String periodeBulan,
    required List<({String namaSantri, String nominalPokokFormatted})> items,
    required String totalNominalUnikFormatted,
  }) {
    final buffer = StringBuffer()
      ..writeln(
        "Assalamu'alaikum Bapak/Ibu *$namaWali*, berikut rincian Infaq Gabungan Keluarga $namaTpq ($periodeBulan):",
      );
    for (final item in items) {
      buffer.writeln('- ${item.namaSantri}: ${item.nominalPokokFormatted}');
    }
    buffer
      ..writeln('')
      ..writeln('Total Transfer Kode Unik: *$totalNominalUnikFormatted*')
      ..write('Jazakumullahu khairan katsiran.');
    return buffer.toString();
  }

  static Uri buildWaUri(String phone628, String text) {
    final encoded = Uri.encodeComponent(text);
    return Uri.parse('https://wa.me/$phone628?text=$encoded');
  }

  static Future<bool> openWhatsAppChat(String? rawPhone, String text) async {
    final phone = normalizeWaNumber(rawPhone);
    if (phone == null) return false;
    final uri = buildWaUri(phone, text);
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
