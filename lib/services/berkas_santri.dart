import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// Rows of text from a student list: an Excel workbook (.xlsx) or a CSV file.
///
/// Throws a [FormatException] when the file is neither.
List<List<String>> bacaBerkasSantri(Uint8List bytes) {
  // Every .xlsx is a zip, which starts with "PK".
  if (bytes.length > 3 && bytes[0] == 0x50 && bytes[1] == 0x4B) return _xlsx(bytes);
  // Old .xls files and other binary formats.
  if (bytes.contains(0)) throw const FormatException('bukan berkas teks');
  String teks;
  try {
    teks = utf8.decode(bytes);
  } on FormatException {
    teks = latin1.decode(bytes);
  }
  return _csv(teks);
}

List<List<String>> _csv(String teks) {
  if (teks.startsWith('\uFEFF')) teks = teks.substring(1);
  final awal = teks.split('\n').first;
  // Indonesian Excel separates with semicolons, a paste from a sheet with tabs.
  final pemisah = [',', ';', '\t'].reduce((a, b) => b.allMatches(awal).length > a.allMatches(awal).length ? b : a);
  final baris = <List<String>>[];
  var kolom = <String>[];
  final isi = StringBuffer();
  var kutip = false;
  void tutupKolom() {
    kolom.add(isi.toString().trim());
    isi.clear();
  }

  for (var i = 0; i < teks.length; i++) {
    final c = teks[i];
    if (kutip) {
      if (c != '"') {
        isi.write(c);
      } else if (i + 1 < teks.length && teks[i + 1] == '"') {
        isi.write('"');
        i++;
      } else {
        kutip = false;
      }
    } else if (c == '"' && isi.toString().trim().isEmpty) {
      isi.clear();
      kutip = true;
    } else if (c == pemisah) {
      tutupKolom();
    } else if (c == '\n') {
      tutupKolom();
      baris.add(kolom);
      kolom = [];
    } else {
      isi.write(c);
    }
  }
  tutupKolom();
  baris.add(kolom);
  return baris.where((b) => b.any((k) => k.isNotEmpty)).toList();
}

List<List<String>> _xlsx(Uint8List bytes) {
  try {
    final zip = ZipDecoder().decodeBytes(bytes);
    XmlDocument? buka(String nama) {
      final f = zip.findFile(nama);
      return f == null ? null : XmlDocument.parse(utf8.decode(f.content as List<int>));
    }

    Iterable<XmlElement> semua(XmlNode n, String nama) => n.descendantElements.where((e) => e.name.local == nama);
    String? atribut(XmlElement e, String nama) =>
        e.attributes.where((a) => a.name.local == nama).firstOrNull?.value;
    // Phonetic hints (rPh) are not part of the text.
    String teks(XmlElement e) => semua(e, 't')
        .where((t) => !t.ancestorElements.any((a) => a.name.local == 'rPh'))
        .map((t) => t.innerText)
        .join();

    final sheet = semua(buka('xl/workbook.xml')!, 'sheet').first;
    final id = sheet.attributes.firstWhere((a) => a.name.local == 'id').value;
    final target = atribut(
        semua(buka('xl/_rels/workbook.xml.rels')!, 'Relationship').firstWhere((r) => atribut(r, 'Id') == id), 'Target')!;
    final lembar = buka(target.startsWith('/') ? target.substring(1) : 'xl/$target')!;
    final bersama = buka('xl/sharedStrings.xml');
    final kata = bersama == null ? <String>[] : semua(bersama, 'si').map(teks).toList();

    final hasil = <List<String>>[];
    for (final r in semua(lembar, 'row')) {
      final kolom = <String>[];
      for (final c in r.childElements.where((e) => e.name.local == 'c')) {
        // Empty cells are left out of the file, so the letters give the place.
        var i = kolom.length;
        final alamat = RegExp('^[A-Z]+').stringMatch(atribut(c, 'r') ?? '');
        if (alamat != null) i = alamat.codeUnits.fold(0, (n, u) => n * 26 + u - 64) - 1;
        if (i > 200) continue;
        while (kolom.length <= i) {
          kolom.add('');
        }
        final v = semua(c, 'v').firstOrNull?.innerText ?? '';
        kolom[i] = switch (atribut(c, 't')) {
          's' => kata[int.parse(v)],
          'inlineStr' => teks(c),
          'str' || 'b' => v,
          'e' => '',
          _ => _angka(v),
        }
            .trim();
      }
      if (kolom.any((k) => k.isNotEmpty)) hasil.add(kolom);
    }
    return hasil;
  } catch (e) {
    throw FormatException('berkas Excel tidak terbaca: $e');
  }
}

/// Phone numbers typed as numbers may be stored as 8.12E+10.
String _angka(String v) {
  final n = double.tryParse(v);
  return n != null && n == n.roundToDouble() && n.abs() < 1e15 ? n.toStringAsFixed(0) : v;
}
