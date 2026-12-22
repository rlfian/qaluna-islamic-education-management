import 'dart:io';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/surah_lookup.dart';

class ReportPdfService {
  static Future<Uint8List> buildRaporSantriPdf({
    required String namaTpq,
    required String? namaKepalaTpq,
    required String? ttdImagePath,
    required String namaSantri,
    required String namaWali,
    required String levelBacaan,
    required String nilaiTajwid,
    required String? catatanRapor,
    required List<Map<String, Object?>> recentSetoran,
    required int totalLulusTasmi,
  }) async {
    final doc = pw.Document();
    pw.MemoryImage? ttdImage;
    if (ttdImagePath != null && ttdImagePath.isNotEmpty) {
      final f = File(ttdImagePath);
      if (await f.exists()) {
        ttdImage = pw.MemoryImage(await f.readAsBytes());
      }
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#064E3B'),
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'QALUNA - RAPOR PERKEMBANGAN SANTRI',
                  style: pw.TextStyle(
                    color: PdfColor.fromHex('#F5B731'),
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  namaTpq,
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColor.fromHex('#C8DED5')),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Nama Santri: $namaSantri', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text('Wali Santri: $namaWali'),
                pw.Text('Level Saat Ini: $levelBacaan'),
                pw.Text('Nilai Tajwid Terakhir: $nilaiTajwid'),
                pw.Text('Total Surat Lulus Tasmi\': $totalLulusTasmi surat'),
                if (catatanRapor != null && catatanRapor.isNotEmpty)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 6),
                    child: pw.Text('Catatan Ustadz: $catatanRapor'),
                  ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Riwayat Setoran Terverifikasi',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (recentSetoran.isEmpty)
            pw.Text('Belum ada catatan setoran terverifikasi.')
          else
            pw.TableHelper.fromTextArray(
              headers: ['Tanggal', 'Materi', 'Capaian', 'Nilai'],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#0D6E52')),
              cellPadding: const pw.EdgeInsets.all(6),
              data: recentSetoran.map((r) {
                final tgl = (r['tanggal_waktu'] as String? ?? '').split('T').first;
                final materi = '${KurikulumMateri.labelMetode(r['metode_bacaan'] as String)} - ${r['surat_atau_jilid']}';
                final capaian = r['ayat_atau_halaman'] as String? ?? '-';
                final nilai = '${r['nilai_kelancaran']} (${r['nilai_tajwid']})';
                return [tgl, materi, capaian, nilai];
              }).toList(),
            ),
          pw.SizedBox(height: 28),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text('Kepala $namaTpq'),
                pw.SizedBox(height: 8),
                if (ttdImage != null)
                  pw.Image(ttdImage, width: 90, height: 48, fit: pw.BoxFit.contain)
                else
                  pw.SizedBox(height: 44),
                pw.Text(
                  namaKepalaTpq?.isNotEmpty == true ? namaKepalaTpq! : '( ........................... )',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return doc.save();
  }

  static Future<Uint8List> buildPiagamKhatamPdf({
    required String namaTpq,
    required String? namaKepalaTpq,
    required String? ttdImagePath,
    required String namaSantri,
    required String predikat,
    required String tanggalLulus,
    required String capaianKhatam,
  }) async {
    final doc = pw.Document();
    pw.MemoryImage? ttdImage;
    if (ttdImagePath != null && ttdImagePath.isNotEmpty) {
      final f = File(ttdImagePath);
      if (await f.exists()) {
        ttdImage = pw.MemoryImage(await f.readAsBytes());
      }
    }

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => pw.Container(
          padding: const pw.EdgeInsets.all(24),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColor.fromHex('#064E3B'), width: 4),
            borderRadius: pw.BorderRadius.circular(12),
          ),
          child: pw.Container(
            padding: const pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColor.fromHex('#F5B731'), width: 1.5),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  'PIAGAM PENGHARGAAN KHATAM & TASMI\'',
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromHex('#064E3B'),
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  namaTpq,
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromHex('#8A4800'),
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Text('Diberikan kepada ananda:'),
                pw.SizedBox(height: 8),
                pw.Text(
                  namaSantri,
                  style: pw.TextStyle(
                    fontSize: 28,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromHex('#102A22'),
                  ),
                ),
                pw.SizedBox(height: 12),
                pw.Text(
                  'Telah menyelesaikan $capaianKhatam dengan predikat $predikat pada tanggal $tanggalLulus.',
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 13),
                ),
                pw.SizedBox(height: 28),
                pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Column(
                    children: [
                      pw.Text('Kepala $namaTpq'),
                      pw.SizedBox(height: 6),
                      if (ttdImage != null)
                        pw.Image(ttdImage, width: 100, height: 50, fit: pw.BoxFit.contain)
                      else
                        pw.SizedBox(height: 46),
                      pw.Text(
                        namaKepalaTpq?.isNotEmpty == true ? namaKepalaTpq! : '( ........................... )',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return doc.save();
  }

  /// Builds privacy-safe Google Apps Script Web Report URL using `#token=...` URL fragment
  /// so tokens are never sent in HTTP Referer/server access logs (FR-10).
  static String? buildRaporWebUrl({
    required String? appsScriptBaseUrl,
    required String kodeAksesRapor,
  }) {
    if (appsScriptBaseUrl == null || appsScriptBaseUrl.trim().isEmpty) {
      return null;
    }
    final clean = appsScriptBaseUrl.trim().split('#').first;
    return '$clean#token=$kodeAksesRapor';
  }
}
