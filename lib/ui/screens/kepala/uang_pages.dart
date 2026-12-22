import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../services/keluarga_infaq.dart';
import '../../../services/qris_service.dart';
import '../../../services/tpq_repository.dart';
import '../../../services/wa_service.dart';
import '../../widgets/qaluna_widgets.dart';

/// "2026-12" -> "Desember", with the year when it is not this year.
String bulanIndo(String ym) {
  final p = ym.split('-');
  final nama = namaBulan[int.parse(p[1]) - 1];
  return p[0] == '${DateTime.now().year}' ? nama : '$nama ${p[0]}';
}

String gabungNama(List<String> n) =>
    n.length < 2 ? n.join() : '${n.sublist(0, n.length - 1).join(', ')} dan ${n.last}';

/// Marks bills paid and books what really came in: siblings that pay together
/// transfer one amount with one unique code.
Future<void> lunasiBersama(TpqRepository repo, List<Map<String, Object?>> bills, {String metode = 'QRIS_UNIK', String? catatan}) async {
  final gabung = bills.length > 1 && KeluargaInfaq.satuTransfer(bills);
  for (final (i, t) in bills.indexed) {
    await repo.markTagihanLunas(
      t['id'] as int,
      metodeBayar: metode,
      catatan: catatan,
      nominalDiterima: !gabung ? null : (t['nominal_pokok'] as int) + (i == 0 ? KeluargaInfaq.kode(bills) : 0),
    );
  }
}

/// Opens WhatsApp with the family's bill; copies it when WhatsApp cannot open.
Future<void> kirimTagihan(BuildContext context, TpqRepository repo, KeluargaInfaq k, Map<String, Object?>? profil) async {
  final pesan = k.pesan(profil?['nama_tpq'] as String? ?? 'TPQ', template: profil?['template_wa_infaq'] as String?);
  final ok = await WaService.openWhatsAppChat(k.noWa, pesan);
  for (final t in k.belumLunas) {
    await repo.markTagihanTerkirim(t['id'] as int);
  }
  if (!ok) {
    await Clipboard.setData(ClipboardData(text: pesan));
    if (context.mounted) kabarkan(context, 'WhatsApp tidak bisa dibuka untuk ${k.namaWali}. Pesannya sudah disalin.');
  }
}

/// Paste a bank notification and find which family sent the money.
class CocokkanPage extends StatefulWidget {
  final TpqRepository repo;
  const CocokkanPage({super.key, required this.repo});

  @override
  State<CocokkanPage> createState() => _CocokkanPageState();
}

class _Cocok {
  final int nominal;
  final double potongan;
  final List<Map<String, Object?>> tagihan;
  const _Cocok(this.nominal, this.potongan, this.tagihan);
}

class _CocokkanPageState extends State<CocokkanPage> {
  final _teks = TextEditingController();
  List<_Cocok> _hasil = [];
  Map<int, Map<String, Object?>> _santri = {};
  int _i = 0;
  bool _dicari = false;
  final _guard = TapGuard();

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  Future<void> _cari(String teks) async {
    final semua = await widget.repo.listTagihan(onlyUnpaid: true);
    final santri = await widget.repo.listSantri(activeOnly: false);
    final cocok = QrisService.parseBankMutationSmartPaste(teks, await widget.repo.listOpenTagihanCandidates());
    if (!mounted || teks != _teks.text) return;
    // Siblings that match as one family are one result.
    final grup = <String, _Cocok>{};
    for (final m in cocok) {
      final c = m.candidate;
      final key = m.isGroupMatch ? '${c.periodeBulan}|${c.grupBayarKode}' : 't${c.tagihanId}';
      final t = semua.where((t) => t['id'] == c.tagihanId).firstOrNull;
      if (t == null) continue;
      grup.putIfAbsent(key, () => _Cocok(m.detectedAmount, m.estimatedMdrPercent, [])).tagihan.add(t);
    }
    setState(() {
      _santri = {for (final s in santri) s['id'] as int: s};
      _hasil = grup.values.toList();
      _i = 0;
      _dicari = teks.trim().isNotEmpty;
    });
  }

  Future<void> _lunas() => _guard.run(() async {
        final h = _hasil[_i];
        await lunasiBersama(widget.repo, h.tagihan,
            catatan: h.potongan > 0 ? 'Cocok dari notifikasi, potongan ${h.potongan}%' : 'Cocok dari notifikasi');
        if (!mounted) return;
        kabarkan(context, '${h.tagihan.first['nama_wali']} lunas ${bulanIndo(h.tagihan.first['periode_bulan'] as String)}');
        Navigator.pop(context, true);
      });

  @override
  Widget build(BuildContext context) {
    final h = _i < _hasil.length ? _hasil[_i] : null;
    return Halaman(
      title: 'Cocokkan transfer',
      actions: h == null
          ? const []
          : [
              Btn('Tandai lunas', _lunas, icon: Ikon.stamp),
              Btn('Bukan ini', () => setState(() => _i++), line: true),
            ],
      children: [
        Isian(
          'Tempel notifikasi bank',
          controller: _teks,
          minLines: 3,
          keyboard: TextInputType.multiline,
          hint: 'Transfer masuk Rp100.003 dari ...',
          onChanged: _cari,
        ),
        if (!_dicari)
          Align(
            alignment: Alignment.centerLeft,
            child: Tautan('Tempel dari salinan', () async {
              final d = await Clipboard.getData(Clipboard.kTextPlain);
              if (d?.text == null || !mounted) return;
              _teks.text = d!.text!;
              await _cari(_teks.text);
            }, rapat: true),
          ),
        const SizedBox(height: 24),
        if (h != null) ...[
          const JudulBagian('Cocok dengan'),
          const SizedBox(height: 8),
          _kartu(h),
        ] else if (_dicari) ...[
          JudulBagian(_hasil.isEmpty ? 'Belum ada yang cocok' : 'Tidak ada pilihan lain'),
          const SizedBox(height: 4),
          const Tx.sub('Pastikan nominalnya ikut tersalin sampai tiga angka terakhir. Kamu juga bisa menandai lunas dari tabel Infaq.'),
        ],
      ],
    );
  }

  Widget _kartu(_Cocok h) {
    final t = h.tagihan;
    final kode = KeluargaInfaq.kode(t);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: context.w.ink, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Tx(t.first['nama_wali'] as String, weight: w6),
                    Tx.sub(gabungNama([for (final x in t) x['nama_santri'] as String])),
                  ],
                ),
              ),
              for (final x in t.take(3))
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: BookCover(Jilid.fromLevel(_santri[x['santri_id']]?['level_bacaan'] as String?)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FittedBox(child: Tx(QrisService.formatRupiah(h.nominal), size: 40, weight: w8)),
          Tx.sub(h.potongan > 0
              ? 'Infaq ${bulanIndo(t.first['periode_bulan'] as String)}, sudah dipotong biaya QRIS ${h.potongan}%.'
              : 'Angka ${'$kode'.padLeft(3, '0')} di belakang adalah kode ${t.length > 1 ? 'keluarga' : 'santri'} ini.'),
        ],
      ),
    );
  }
}

/// All bills of one family, month by month.
class KeluargaPage extends StatefulWidget {
  final TpqRepository repo;
  final Map<String, Object?>? profil;

  /// Picks this family out of the refreshed bills.
  final bool Function(KeluargaInfaq) ini;

  const KeluargaPage({super.key, required this.repo, required this.profil, required this.ini});

  @override
  State<KeluargaPage> createState() => _KeluargaPageState();
}

class _KeluargaPageState extends State<KeluargaPage> {
  KeluargaInfaq? _k;
  final _guard = TapGuard();

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final semua = KeluargaInfaq.kelompokkan(await widget.repo.listTagihan(), TpqRepository.currentMonthYm());
    if (!mounted) return;
    final k = semua.where(widget.ini).firstOrNull;
    if (k == null) return Navigator.pop(context);
    setState(() => _k = k);
  }

  Future<void> _lunas(List<Map<String, Object?>> bills) => _guard.run(() async {
        await lunasiBersama(widget.repo, bills, metode: 'TUNAI', catatan: 'Ditandai bendahara');
        await _muat();
      });

  Future<void> _batal(List<Map<String, Object?>> bills) => _guard.run(() async {
        final yes = await tanyakan(
          context,
          'Batalkan lunas ${bulanIndo(bills.first['periode_bulan'] as String)}?',
          'Catatannya di Buku kas ikut dihapus.',
          'Batalkan lunas',
        );
        if (!yes) return;
        for (final t in bills) {
          await widget.repo.cancelTagihanLunas(t['id'] as int);
        }
        await _muat();
      });

  Future<void> _diMuka() async {
    final n = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Tx('Bayar beberapa bulan sekaligus', size: 20, weight: w7),
              const SizedBox(height: 4),
              const Tx.sub('Tagihan dibuat mulai bulan ini untuk semua anak di keluarga ini.'),
              const SizedBox(height: 8),
              for (final b in const [2, 3, 6]) RuledRow(title: '$b bulan', onTap: () => Navigator.pop(ctx, b)),
            ],
          ),
        ),
      ),
    );
    if (n == null) return;
    final now = DateTime.now();
    final bulan = [for (var i = 0; i < n; i++) TpqRepository.currentMonthYm(DateTime(now.year, now.month + i))];
    var dibuat = 0;
    for (final id in {for (final t in _k!.tagihan) t['santri_id'] as int}) {
      dibuat += await widget.repo.generateBayarDiMuka(id, bulan);
    }
    await _muat();
    if (mounted) kabarkan(context, dibuat == 0 ? 'Tagihan bulan itu sudah ada' : '$dibuat tagihan dibuat');
  }

  @override
  Widget build(BuildContext context) {
    final k = _k;
    if (k == null) return const Scaffold(body: SafeArea(child: KerangkaMuat('Mengambil tagihan')));
    final bulan = ({for (final t in k.tagihan) t['periode_bulan'] as String}.toList())..sort((a, b) => b.compareTo(a));
    return Halaman(
      title: k.namaWali,
      actions: [
        if (k.belumLunas.isNotEmpty)
          Btn('Ingatkan lewat WA', () async {
            await kirimTagihan(context, widget.repo, k, widget.profil);
            await _muat();
          }),
      ],
      children: [
        Tx.sub(gabungNama(k.anak)),
        const SizedBox(height: 12),
        for (final ym in bulan) _bulan(k, ym),
        const SizedBox(height: 16),
        Btn('Bayar beberapa bulan sekaligus', _diMuka, line: true),
      ],
    );
  }

  Widget _bulan(KeluargaInfaq k, String ym) {
    final buka = k.terbuka(ym);
    final semua = k.bulan(ym);
    final masuk = semua.fold(0, (n, t) => n + (t['nominal_pokok'] as int));
    final terkirim = buka.isNotEmpty && buka.every((t) => t['status_pembayaran'] == 'TERKIRIM');
    return RuledRow(
      title: bulanIndo(ym),
      urgent: buka.isNotEmpty,
      subtitle: buka.isEmpty
          ? '${QrisService.formatRupiah(masuk)}, lunas'
          : '${QrisService.formatRupiah(KeluargaInfaq.total(buka))} belum dibayar${terkirim ? ', sudah diingatkan' : ''}',
      trailing: buka.isEmpty
          ? Tautan('Batalkan', () => _batal(semua), rapat: true, color: context.w.sub)
          : Btn('Lunas', () => _lunas(buka), hug: true, line: true, height: 48),
    );
  }
}

/// WhatsApp opens one chat at a time, so each family gets its own button.
class IngatkanPage extends StatefulWidget {
  final TpqRepository repo;
  final Map<String, Object?>? profil;
  final List<KeluargaInfaq> keluarga;

  const IngatkanPage({super.key, required this.repo, required this.profil, required this.keluarga});

  @override
  State<IngatkanPage> createState() => _IngatkanPageState();
}

class _IngatkanPageState extends State<IngatkanPage> {
  late final Set<KeluargaInfaq> _sudah = {
    for (final k in widget.keluarga)
      if (k.belumLunas.every((t) => t['status_pembayaran'] == 'TERKIRIM')) k,
  };

  Future<void> _kirim(KeluargaInfaq k) async {
    await kirimTagihan(context, widget.repo, k, widget.profil);
    if (mounted) setState(() => _sudah.add(k));
  }

  @override
  Widget build(BuildContext context) {
    final berikut = widget.keluarga.where((k) => !_sudah.contains(k)).firstOrNull;
    return Halaman(
      title: 'Ingatkan lewat WA',
      actions: [
        berikut == null
            ? Btn('Selesai', () => Navigator.pop(context))
            : Btn('Kirim ke ${berikut.namaWali}', () => _kirim(berikut), icon: Ikon.send),
      ],
      children: [
        const Tx.sub('WhatsApp terbuka satu per satu dengan pesan yang sudah terisi. Tekan kirim, lalu kembali ke sini.'),
        const SizedBox(height: 12),
        for (final k in widget.keluarga)
          RuledRow(
            title: k.namaWali,
            subtitle: '${QrisService.formatRupiah([for (final b in k.bulanBelumLunas) KeluargaInfaq.total(k.terbuka(b))].fold(0, (a, b) => a + b))}, '
                '${gabungNama([for (final b in k.bulanBelumLunas) bulanIndo(b)])}',
            trailing: _sudah.contains(k)
                ? Tautan('Kirim lagi', () => _kirim(k), rapat: true, color: context.w.sub)
                : Btn('Kirim', () => _kirim(k), hug: true, line: true, height: 48),
          ),
      ],
    );
  }
}

/// Money in or out, typed on a large keypad.
class CatatUangPage extends StatefulWidget {
  final TpqRepository repo;
  const CatatUangPage({super.key, required this.repo});

  @override
  State<CatatUangPage> createState() => _CatatUangPageState();
}

class _CatatUangPageState extends State<CatatUangPage> {
  String _jenis = 'KELUAR';
  String _kategori = 'Belanja';
  int _nominal = 0;
  final _ket = TextEditingController();
  final _guard = TapGuard();

  static const _pilihan = {
    'KELUAR': ['Belanja', 'Operasional', 'Lainnya'],
    'MASUK': ['Donasi', 'Infaq', 'Lainnya'],
  };

  @override
  void dispose() {
    _ket.dispose();
    super.dispose();
  }

  void _ketik(String k) => setState(() {
        final s = k.isEmpty ? '${_nominal ~/ 10}' : '$_nominal$k';
        if (s.length <= 10) _nominal = int.parse(s);
      });

  Future<void> _simpan() => _guard.run(() async {
        await widget.repo.addKasManual(jenis: _jenis, kategori: _kategori, nominal: _nominal, keterangan: _ket.text.trim());
        if (mounted) Navigator.pop(context, true);
      });

  @override
  Widget build(BuildContext context) {
    // The phone's own keyboard takes the place of the number keys.
    final mengetik = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Halaman(
      title: 'Catat uang',
      below: mengetik
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: PapanAngka(onKey: _ketik, kiri: '000'),
            ),
      actions: [
        Btn(_jenis == 'MASUK' ? 'Simpan pemasukan' : 'Simpan pengeluaran', _nominal > 0 ? _simpan : null),
      ],
      children: [
        PilihanBaris(
          const [('MASUK', 'Uang masuk'), ('KELUAR', 'Uang keluar')],
          _jenis,
          (v) => setState(() {
            _jenis = v;
            _kategori = _pilihan[v]!.first;
          }),
        ),
        const SizedBox(height: 24),
        Semantics(
          liveRegion: true,
          child: FittedBox(fit: BoxFit.scaleDown, child: Tx(QrisService.formatRupiah(_nominal), size: 40, weight: w8)),
        ),
        const SizedBox(height: 20),
        Isian('Untuk apa', controller: _ket, hint: '10 buku Iqro', capitalization: TextCapitalization.sentences),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final k in _pilihan[_jenis]!)
              Pilihan(k, k == _kategori, () => setState(() => _kategori = k), padding: 12),
          ],
        ),
      ],
    );
  }
}
