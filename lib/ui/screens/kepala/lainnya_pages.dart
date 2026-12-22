import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../services/backup_sync_service.dart';
import '../../../services/cloud_sync_service.dart';
import '../../../services/qris_service.dart';
import '../../../services/tpq_repository.dart';
import '../../widgets/qaluna_widgets.dart';

const _cadanganKey = 'qaluna_cadangan_terakhir';

/// Day of the last backup made on this phone.
Future<DateTime?> cadanganTerakhir() async =>
    DateTime.tryParse((await SharedPreferences.getInstance()).getString(_cadanganKey) ?? '');

/// "Terakhir hari Ahad, 2 hari lalu."
String kapanCadangan(DateTime? t, {bool lengkap = false}) {
  if (t == null) return 'Belum pernah dicadangkan';
  final now = DateTime.now();
  final beda = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(t.year, t.month, t.day)).inDays;
  final hari = switch (beda) {
    0 => 'hari ini',
    1 => 'kemarin',
    < 7 => 'hari ${namaHari[t.weekday - 1]}',
    _ => '${t.day} ${namaBulan[t.month - 1]}',
  };
  return 'Terakhir $hari${lengkap && beda > 1 ? ', $beda hari lalu.' : lengkap ? '.' : ''}';
}

class CadanganPage extends StatefulWidget {
  final TpqRepository repo;
  const CadanganPage({super.key, required this.repo});

  @override
  State<CadanganPage> createState() => _CadanganPageState();
}

class _CadanganPageState extends State<CadanganPage> {
  final _sandi = TextEditingController();
  bool _lihat = false;
  bool _sibuk = false;
  String? _error;
  DateTime? _terakhir;
  final _guard = TapGuard();

  @override
  void initState() {
    super.initState();
    cadanganTerakhir().then((t) {
      if (mounted) setState(() => _terakhir = t);
    });
  }

  @override
  void dispose() {
    _sandi.dispose();
    super.dispose();
  }

  bool _sandiCukup() {
    final ok = _sandi.text.trim().length >= 6;
    setState(() => _error = ok ? null : 'Buat kata sandi minimal 6 huruf atau angka.');
    return ok;
  }

  Future<void> _tercadang() async {
    final now = DateTime.now();
    await (await SharedPreferences.getInstance()).setString(_cadanganKey, now.toIso8601String());
    if (mounted) setState(() => _terakhir = now);
  }

  Future<void> _simpan({required bool kirim}) => _guard.run(() async {
        if (!_sandiCukup()) return;
        setState(() => _sibuk = true);
        try {
          final isi = await BackupSyncService.exportEncryptedTpqBak(widget.repo.db, passphrase: _sandi.text.trim());
          final nama = 'cadangan_${TpqRepository.todayYmd()}.tpqbak';
          if (kirim) {
            final file = File(p.join((await getTemporaryDirectory()).path, nama));
            await file.writeAsString(isi);
            final r = await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], text: 'Cadangan data QALUNA'));
            if (r.status != ShareResultStatus.success) return;
          } else if (await FilePicker.saveFile(fileName: nama, bytes: utf8.encode(isi)) == null) {
            return;
          }
          await _tercadang();
          if (mounted) kabarkan(context, kirim ? 'Cadangan dikirim' : 'Cadangan tersimpan di HP');
        } finally {
          if (mounted) setState(() => _sibuk = false);
        }
      });

  Future<void> _pulihkan() => _guard.run(() async {
        final files = await FilePicker.pickFiles();
        if (files.isEmpty || files.first.path == null || !mounted) return;
        final sandi = await mintaSandiCadangan(context);
        if (sandi == null || !mounted) return;
        // The next sync brings back whatever the server still has.
        final isi = CloudSyncService.isLoggedIn
            ? 'Semua data sekarang diganti isi cadangan. Santri yang masih ada di server akan muncul lagi setelah data disamakan.'
            : 'Semua data sekarang diganti isi cadangan.';
        if (!await tanyakan(context, 'Ganti data di HP ini?', isi, 'Ganti data')) return;
        try {
          final n = await BackupSyncService.restoreEncryptedTpqBak(
            widget.repo.db,
            bakJsonContent: utf8.decode(await File(files.first.path!).readAsBytes()),
            passphrase: sandi,
          );
          if (mounted) kabarkan(context, 'Data kembali, $n catatan dipulihkan');
        } catch (_) {
          if (mounted) await showActionMessage(context, 'Berkas atau kata sandinya tidak cocok. Data di HP ini tidak berubah.');
        }
      });

  Future<void> _sinkron(bool on) async {
    if (!CloudSyncService.isLoggedIn) {
      await showActionMessage(context, 'Keluar dulu, lalu masuk dengan akun Google supaya data bisa dibagikan ke HP lain.');
      return;
    }
    await CloudSyncService.aturOtomatis(on);
    if (!mounted) return;
    setState(() {});
    if (on) await _sinkronSekarang();
  }

  Future<void> _sinkronSekarang() => _guard.run(() async {
        kabarkan(context, 'Menyamakan data dengan HP lain');
        try {
          await CloudSyncService.syncLocalToCloud(widget.repo);
          final n = await CloudSyncService.pullFromCloud(widget.repo);
          if (mounted) kabarkan(context, n == 0 ? 'Data sudah sama' : 'Data sudah sama, $n setoran baru masuk');
        } catch (_) {
          if (mounted) kabarkan(context, 'Belum tersambung. Cek internet lalu coba lagi.');
        }
      });

  @override
  Widget build(BuildContext context) {
    final masuk = CloudSyncService.isLoggedIn;
    return Halaman(
      title: 'Simpan cadangan',
      actions: [
        Btn(_sibuk ? 'Menyiapkan' : 'Simpan ke HP', () => _simpan(kirim: false), busy: _sibuk),
        Btn('Kirim ke WA sendiri', _sibuk ? null : () => _simpan(kirim: true), line: true),
      ],
      children: [
        Tx(kapanCadangan(_terakhir, lengkap: true), size: 20, weight: w7),
        const SizedBox(height: 8),
        const Tx.sub('Kalau HP hilang atau rusak, data TPQ bisa dikembalikan dari cadangan ini.'),
        const SizedBox(height: 20),
        Isian(
          'Buat kata sandi cadangan',
          controller: _sandi,
          obscure: !_lihat,
          error: _error,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          right: Tautan(_lihat ? 'Tutup' : 'Lihat', () => setState(() => _lihat = !_lihat)),
          help: 'Catat dan simpan di tempat aman, jangan di buku kas. Tanpa kata sandi ini, cadangan tidak bisa dibuka.',
        ),
        const SizedBox(height: 24),
        SakelarBaris(
          'Samakan dengan HP lain',
          masuk && CloudSyncService.otomatis,
          _sinkron,
          subtitle: masuk
              ? (CloudSyncService.otomatis ? 'Otomatis setiap ada internet' : 'Dimatikan, HP lain tidak menerima data baru')
              : 'Perlu masuk dengan akun Google',
          ruled: true,
        ),
        if (masuk) RuledRow(title: 'Samakan sekarang', subtitle: 'Kirim data dan ambil setoran dari HP ustadz', onTap: _sinkronSekarang),
        RuledRow(title: 'Pulihkan dari cadangan', subtitle: 'Mengganti data di HP ini', onTap: _pulihkan),
      ],
    );
  }
}

/// The password that was chosen when the backup was made.
Future<String?> mintaSandiCadangan(BuildContext context) {
  final ctrl = TextEditingController();
  var lihat = false;
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: const Text('Buka cadangan'),
        content: SingleChildScrollView(
          child: Isian(
            'Kata sandi cadangan',
            controller: ctrl,
            obscure: !lihat,
            autofocus: true,
            right: Tautan(lihat ? 'Tutup' : 'Lihat', () => setD(() => lihat = !lihat)),
            help: 'Yang dibuat saat cadangan ini disimpan.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Buka')),
        ],
      ),
    ),
  );
}

/// Payment picture for parents, and the signature printed on reports.
class QrisPage extends StatefulWidget {
  final TpqRepository repo;
  const QrisPage({super.key, required this.repo});

  @override
  State<QrisPage> createState() => _QrisPageState();
}

class _QrisPageState extends State<QrisPage> {
  Map<String, Object?>? _p;
  String? _gambar, _ttd;
  bool _otomatis = false;
  String _kode = '';
  final List<List<Offset>> _goresan = [];
  bool _tulisBaru = true;
  final _padKey = GlobalKey();
  final _guard = TapGuard();

  @override
  void initState() {
    super.initState();
    widget.repo.getProfile().then((p) {
      if (!mounted) return;
      setState(() {
        _p = p;
        _gambar = p?['qris_image_path'] as String?;
        _ttd = p?['ttd_image_path'] as String?;
        _otomatis = p?['qris_mode'] == 'DINAMIS_UNIK';
        _kode = p?['qris_static_payload'] as String? ?? '';
        _tulisBaru = !_ada(_ttd);
      });
    });
  }

  bool _ada(String? path) => path != null && path.isNotEmpty && File(path).existsSync();

  Future<String?> _ambilGambar(String awalan) async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty || files.first.path == null) return null;
    final dir = await getApplicationDocumentsDirectory();
    final dest = p.join(dir.path, '${awalan}_${DateTime.now().millisecondsSinceEpoch}.png');
    await File(files.first.path!).copy(dest);
    return dest;
  }

  Future<void> _aturOtomatis(bool on) async {
    if (!on) return setState(() => _otomatis = false);
    if (!QrisService.isValidQrisPayload(_kode)) {
      final kode = await _mintaKode();
      if (kode == null) return;
      _kode = kode;
    }
    if (!mounted) return;
    final berhasil = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Coba transfer Rp1.000'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Tx('Pindai dari HP lain. Nominal Rp1.000 harus muncul sendiri.'),
              const SizedBox(height: 16),
              KotakQr(QrisService.convertStaticToDynamicQris(_kode, 1000), size: 200),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Tidak muncul')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Berhasil')),
        ],
      ),
    );
    if (mounted) setState(() => _otomatis = berhasil ?? false);
  }

  Future<String?> _mintaKode() {
    final ctrl = TextEditingController(text: _kode);
    String? error;
    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Tempel isi kode QRIS'),
          content: SingleChildScrollView(
            child: Isian('Isi kode QRIS',
                controller: ctrl,
                minLines: 3,
                error: error,
                help: 'Pindai gambar QRIS dengan aplikasi pembaca kode QR, lalu salin tulisannya ke sini. Awalnya 000201.'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            TextButton(
              onPressed: () {
                final v = ctrl.text.trim();
                QrisService.isValidQrisPayload(v)
                    ? Navigator.pop(ctx, v)
                    : setD(() => error = 'Kodenya belum lengkap. Salin seluruh tulisannya.');
              },
              child: const Text('Lanjut'),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _simpanGoresan() async {
    if (_goresan.isEmpty) return null;
    final size = (_padKey.currentContext!.findRenderObject()! as RenderBox).size;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec)..scale(3);
    // Always dark ink: it is printed on white paper.
    _GoresanPainter(_goresan, Colors.black).paint(canvas, size);
    final img = await rec.endRecording().toImage((size.width * 3).round(), (size.height * 3).round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'ttd_kepala_tpq_${DateTime.now().millisecondsSinceEpoch}.png'));
    await file.writeAsBytes(png!.buffer.asUint8List());
    return file.path;
  }

  Future<void> _simpan() => _guard.run(() async {
        final ttd = await _simpanGoresan() ?? _ttd;
        await widget.repo.upsertProfile(
          namaTpq: _p?['nama_tpq'] as String? ?? 'TPQ',
          ttdImagePath: ttd,
          qrisImagePath: _gambar,
          qrisMode: _otomatis ? 'DINAMIS_UNIK' : 'STATIS',
          qrisStaticPayload: _kode,
        );
        if (!mounted) return;
        kabarkan(context, 'QRIS dan tanda tangan tersimpan');
        Navigator.pop(context, true);
      });

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Halaman(
      title: 'QRIS dan tanda tangan',
      actions: [Btn('Simpan', _p == null ? null : _simpan)],
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox.square(
              dimension: 120,
              child: _ada(_gambar)
                  ? Image.file(File(_gambar!), fit: BoxFit.contain, semanticLabel: 'Gambar QRIS')
                  : QrisService.isValidQrisPayload(_kode)
                      ? KotakQr(_kode, size: 120)
                      : Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(border: Border.all(color: w.ctl), borderRadius: BorderRadius.circular(4)),
                          child: const Tx.sub('Belum ada', size: 14),
                        ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Tx('QRIS ${_p?['nama_tpq'] ?? ''}', weight: w7),
                  const SizedBox(height: 4),
                  const Tx.sub('Wali melihat gambar ini saat membayar infaq.'),
                  Tautan(_ada(_gambar) || QrisService.isValidQrisPayload(_kode) ? 'Ganti gambar' : 'Pasang gambar', () async {
                    final g = await _ambilGambar('qris_statis_tpq');
                    if (g != null && mounted) setState(() => _gambar = g);
                  }, rapat: true),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SakelarBaris('Isi nominal otomatis', _otomatis, _aturOtomatis,
            subtitle: _otomatis ? 'Wali tidak perlu mengetik nominal' : 'Coba dulu dengan transfer Rp1.000', ruled: true),
        const SizedBox(height: 24),
        const Tx('Tanda tangan kepala', weight: w6),
        const SizedBox(height: 8),
        Container(
          key: _padKey,
          height: 112,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            // The saved signature is dark ink, so its paper stays white.
            color: _tulisBaru ? null : Colors.white,
            border: Border.all(color: w.ctl),
            borderRadius: BorderRadius.circular(12),
          ),
          child: !_tulisBaru
              ? Image.file(File(_ttd!), fit: BoxFit.contain, semanticLabel: 'Tanda tangan tersimpan')
              : Semantics(
                  label: 'Bidang tanda tangan, tulis dengan jari',
                  // Wins over the page scroll while signing.
                  child: RawGestureDetector(
                    gestures: {
                      _GoresGesture: GestureRecognizerFactoryWithHandlers<_GoresGesture>(
                        _GoresGesture.new,
                        (g) => g
                          ..onStart = ((d) => setState(() => _goresan.add([d.localPosition])))
                          ..onUpdate = ((d) => setState(() => _goresan.last.add(d.localPosition))),
                      ),
                    },
                    child: CustomPaint(
                      painter: _GoresanPainter(_goresan, w.ink),
                      size: Size.infinite,
                      child: _goresan.isEmpty ? const Center(child: Tx.sub('Tulis dengan jari di sini')) : null,
                    ),
                  ),
                ),
        ),
        Row(
          children: [
            const Expanded(child: Tx.sub('Tercetak di rapor dan piagam')),
            Tautan(_tulisBaru && _goresan.isEmpty ? 'Pakai foto' : 'Ulangi', () async {
              if (_tulisBaru && _goresan.isEmpty) {
                final g = await _ambilGambar('ttd_kepala_tpq');
                if (g != null && mounted) {
                  setState(() {
                    _ttd = g;
                    _tulisBaru = false;
                  });
                }
                return;
              }
              setState(() {
                _goresan.clear();
                _tulisBaru = true;
              });
            }, rapat: true),
          ],
        ),
      ],
    );
  }
}

class _GoresGesture extends EagerPanRecognizer {}

class _GoresanPainter extends CustomPainter {
  final List<List<Offset>> goresan;
  final Color color;
  const _GoresanPainter(this.goresan, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final g in goresan) {
      if (g.length == 1) {
        canvas.drawCircle(g.first, 1.5, Paint()..color = color);
        continue;
      }
      final path = Path()..moveTo(g.first.dx, g.first.dy);
      for (var i = 1; i < g.length; i++) {
        final mid = (g[i - 1] + g[i]) / 2;
        path.quadraticBezierTo(g[i - 1].dx, g[i - 1].dy, mid.dx, mid.dy);
      }
      path.lineTo(g.last.dx, g.last.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_GoresanPainter old) => true;
}

/// QR code that stays black on white, also in dark mode, so it can be scanned.
class KotakQr extends StatelessWidget {
  final String data;
  final double size;
  const KotakQr(this.data, {super.key, required this.size});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        color: Colors.white,
        child: QrImageView(data: data, padding: EdgeInsets.all(context.w.isDark ? 8 : 0), semanticsLabel: 'Kode QRIS'),
      );
}

/// Name, address, default infaq and the web report address.
class ProfilTpqPage extends StatefulWidget {
  final TpqRepository repo;
  const ProfilTpqPage({super.key, required this.repo});

  @override
  State<ProfilTpqPage> createState() => _ProfilTpqPageState();
}

class _ProfilTpqPageState extends State<ProfilTpqPage> {
  final _nama = TextEditingController();
  final _kepala = TextEditingController();
  final _alamat = TextEditingController();
  final _infaq = TextEditingController();
  final _web = TextEditingController();
  String? _error;
  final _guard = TapGuard();

  @override
  void initState() {
    super.initState();
    widget.repo.getProfile().then((p) {
      if (!mounted || p == null) return;
      _nama.text = p['nama_tpq'] as String? ?? '';
      _kepala.text = p['nama_kepala_tpq'] as String? ?? '';
      _alamat.text = p['alamat'] as String? ?? '';
      _infaq.text = '${p['nominal_infaq_default'] ?? 0}';
      _web.text = p['rapor_apps_script_url'] as String? ?? '';
    });
  }

  @override
  void dispose() {
    for (final c in [_nama, _kepala, _alamat, _infaq, _web]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() => _guard.run(() async {
        setState(() => _error = _nama.text.trim().isEmpty ? 'Isi nama TPQ dulu.' : null);
        if (_error != null) return;
        await widget.repo.upsertProfile(
          namaTpq: _nama.text,
          namaKepalaTpq: _kepala.text,
          alamat: _alamat.text,
          nominalInfaqDefault: int.tryParse(_infaq.text) ?? 0,
          raporAppsScriptUrl: _web.text,
        );
        if (mounted) Navigator.pop(context, true);
      });

  @override
  Widget build(BuildContext context) => Halaman(
        title: 'Profil TPQ',
        actions: [Btn('Simpan', _simpan)],
        children: [
          Isian('Nama TPQ', controller: _nama, error: _error, capitalization: TextCapitalization.words),
          const SizedBox(height: 16),
          Isian('Nama kepala', controller: _kepala, capitalization: TextCapitalization.words, help: 'Tercetak di rapor dan piagam.'),
          const SizedBox(height: 16),
          Isian('Alamat', controller: _alamat, minLines: 2, capitalization: TextCapitalization.sentences),
          const SizedBox(height: 16),
          Isian('Infaq per santri, per bulan',
              controller: _infaq,
              keyboard: TextInputType.number,
              formatters: [FilteringTextInputFormatter.digitsOnly],
              help: 'Berlaku untuk tagihan berikutnya. Isi 0 kalau gratis.'),
          const SizedBox(height: 16),
          Isian('Alamat rapor web',
              controller: _web, keyboard: TextInputType.url, help: 'Boleh kosong. Hanya untuk TPQ yang memasang rapor di Google Apps Script.'),
        ],
      );
}
