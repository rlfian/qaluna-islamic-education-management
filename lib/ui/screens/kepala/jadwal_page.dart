import 'package:flutter/material.dart';

import '../../../services/tpq_repository.dart';
import '../../../services/wa_service.dart';
import '../../widgets/qaluna_widgets.dart';

String jamTitik(Object? jam) => (jam as String? ?? '').replaceAll(':', '.');

/// Lets the Kepala pick who replaces an absent ustadz, then opens WhatsApp.
Future<bool> pilihPengganti(BuildContext context, TpqRepository repo, Map<String, Object?> kelas, {DateTime? tanggal}) async {
  final hari = tanggal ?? DateTime.now();
  final utama = kelas['ustadz_utama_id'];
  final ustadz = [for (final u in await repo.listUstadz()) if (u['id'] != utama) u];
  if (!context.mounted) return false;
  final pilih = await showModalBottomSheet<Object>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Tx('Siapa menggantikan ${kelas['nama_kelas']}?', size: 20, weight: w7),
            const SizedBox(height: 4),
            const Tx.sub('WhatsApp terbuka dengan pesan permintaan tolong.'),
            const SizedBox(height: 8),
            for (final u in ustadz)
              RuledRow(title: u['nama'] as String, subtitle: u['spesialisasi'] as String?, onTap: () => Navigator.pop(ctx, u)),
            RuledRow(title: 'Belum ada pengganti', subtitle: 'Catat dulu bahwa ustadznya izin', onTap: () => Navigator.pop(ctx, 'izin')),
          ],
        ),
      ),
    ),
  );
  if (pilih == null) return false;
  final u = pilih is Map<String, Object?> ? pilih : null;
  await repo.setSesiStatus(
    jadwalId: (kelas['jadwal_id'] ?? kelas['id']) as int,
    tanggalYmd: TpqRepository.todayYmd(hari),
    status: 'IZIN',
    ustadzPenggantiId: u?['id'] as int?,
    catatan: 'Ustadz utama izin',
  );
  if (u != null) {
    final kapan = TpqRepository.todayYmd(hari) == TpqRepository.todayYmd() ? 'hari ini' : tanggalIndo(hari);
    final ok = await WaService.openWhatsAppChat(
      u['no_wa'] as String?,
      "Assalamu'alaikum ${u['nama']}, mohon bantuan menggantikan kelas ${kelas['nama_kelas']} pukul ${jamTitik(kelas['jam_mulai'])} $kapan.",
    );
    if (!ok && context.mounted) kabarkan(context, 'Pengganti tersimpan. Nomor WA-nya belum ada, kabari langsung ya.');
  }
  return true;
}

class JadwalPage extends StatefulWidget {
  final TpqRepository repo;
  const JadwalPage({super.key, required this.repo});

  @override
  State<JadwalPage> createState() => _JadwalPageState();
}

class _JadwalPageState extends State<JadwalPage> {
  DateTime _hari = DateTime.now();
  List<Map<String, Object?>>? _sesi;

  String get _ymd => TpqRepository.todayYmd(_hari);

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final s = await widget.repo.listSesiByTanggal(_ymd);
    if (mounted) setState(() => _sesi = s);
  }

  Future<void> _tambah() async {
    if ((await widget.repo.listUstadz()).isEmpty) {
      if (mounted) await showActionMessage(context, 'Tambahkan ustadz dulu di menu Santri, bagian ustadz.');
      return;
    }
    if (!mounted) return;
    await buka(context, FormJadwalPage(repo: widget.repo, hariKe: _hari.weekday));
    await _muat();
  }

  Future<void> _atur(Map<String, Object?> s) async {
    final v = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Tx('${s['nama_kelas']}, ${jamTitik(s['jam_mulai'])}', size: 20, weight: w7),
              const SizedBox(height: 8),
              RuledRow(title: 'Berjalan seperti biasa', subtitle: '${s['nama_ustadz_utama']} mengajar', onTap: () => Navigator.pop(ctx, 'HADIR')),
              RuledRow(title: '${s['nama_ustadz_utama']} izin', subtitle: 'Pilih pengganti', onTap: () => Navigator.pop(ctx, 'IZIN')),
              RuledRow(title: 'Liburkan kelas ini', onTap: () => Navigator.pop(ctx, 'LIBUR')),
            ],
          ),
        ),
      ),
    );
    if (v == null || !mounted) return;
    if (v == 'IZIN') {
      await pilihPengganti(context, widget.repo, s, tanggal: _hari);
    } else {
      await widget.repo.setSesiStatus(jadwalId: s['id'] as int, tanggalYmd: _ymd, status: v);
    }
    await _muat();
  }

  Future<void> _libur(bool sudah) async {
    if (sudah) {
      for (final s in _sesi!) {
        await widget.repo.setSesiStatus(jadwalId: s['id'] as int, tanggalYmd: _ymd, status: 'HADIR');
      }
    } else {
      await widget.repo.markHariLiburGlobal(_ymd);
    }
    await _muat();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final now = DateTime.now();
    final senin = DateTime(now.year, now.month, now.day - now.weekday + 1);
    final sesi = _sesi;
    final semuaLibur = sesi != null && sesi.isNotEmpty && sesi.every((s) => s['status_sesi'] == 'LIBUR');
    final hariIni = _ymd == TpqRepository.todayYmd();
    return Halaman(
      title: 'Jadwal',
      right: IkonBtn(Ikon.plus, 'Tambah jadwal', _tambah),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      above: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(child: _tab(w, DateTime(senin.year, senin.month, senin.day + i))),
            ],
          ],
        ),
      ),
      actions: [
        if (sesi != null && sesi.isNotEmpty)
          Btn(
            semuaLibur
                ? 'Batalkan libur'
                : 'Liburkan semua kelas ${hariIni ? 'hari ini' : 'hari ${namaHari[_hari.weekday - 1]}'}',
            () => _libur(semuaLibur),
            line: true,
          ),
      ],
      children: [
        if (sesi == null)
          const SizedBox.shrink()
        else if (sesi.isEmpty)
          Kosong(
            'Belum ada kelas',
            'Jadwal hari ${namaHari[_hari.weekday - 1]} berulang setiap minggu. Tambahkan sekali saja.',
            actions: [Btn('Tambah jadwal', _tambah, icon: Ikon.plus)],
          )
        else
          for (final s in sesi) _baris(w, s),
      ],
    );
  }

  Widget _tab(Warna w, DateTime d) {
    final on = TpqRepository.todayYmd(d) == _ymd;
    return Semantics(
      button: true,
      selected: on,
      label: tanggalIndo(d),
      excludeSemantics: true,
      child: Material(
        color: on ? w.ink : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            setState(() => _hari = d);
            _muat();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            alignment: Alignment.center,
            child: FittedBox(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Tx(hariPendek(namaHari[d.weekday - 1]), size: 14, color: on ? w.paper : w.sub),
                  Tx('${d.day}', weight: w7, color: on ? w.paper : w.ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _baris(Warna w, Map<String, Object?> s) {
    final status = s['status_sesi'];
    final kosong = status == 'IZIN' && s['ustadz_pengganti_id'] == null;
    final detail = switch (status) {
      'LIBUR' => 'Diliburkan',
      'IZIN' when kosong => '${s['nama_ustadz_utama']} izin, belum ada pengganti',
      'IZIN' => '${s['nama_ustadz_pengganti']} menggantikan, ${s['ruangan']}',
      _ => '${s['nama_ustadz_utama']}, ${s['ruangan']}',
    };
    return InkWell(
      onTap: () => _atur(s),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: w.line))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(48),
              child: Tx(jamTitik(s['jam_mulai']), weight: w7),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Tx(s['nama_kelas'] as String, weight: w7),
                  Tx(detail, color: kosong ? w.danger : w.sub, weight: kosong ? w6 : FontWeight.w400),
                  if (kosong) ...[
                    const SizedBox(height: 12),
                    Btn('Pilih pengganti', () async {
                      if (await pilihPengganti(context, widget.repo, s, tanggal: _hari)) await _muat();
                    }, height: 48),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FormJadwalPage extends StatefulWidget {
  final TpqRepository repo;
  final int hariKe;
  const FormJadwalPage({super.key, required this.repo, required this.hariKe});

  @override
  State<FormJadwalPage> createState() => _FormJadwalPageState();
}

class _FormJadwalPageState extends State<FormJadwalPage> {
  late int _hari = widget.hariKe;
  int? _ustadz;
  List<Map<String, Object?>> _daftar = [];
  final _kelas = TextEditingController(text: 'Iqro sore');
  final _ruang = TextEditingController(text: 'Teras masjid');
  TimeOfDay _mulai = const TimeOfDay(hour: 16, minute: 0);
  TimeOfDay _selesai = const TimeOfDay(hour: 17, minute: 15);
  String? _error;
  final _guard = TapGuard();

  @override
  void initState() {
    super.initState();
    widget.repo.listUstadz().then((u) {
      if (mounted) {
        setState(() {
          _daftar = u;
          _ustadz = u.firstOrNull?['id'] as int?;
        });
      }
    });
  }

  @override
  void dispose() {
    _kelas.dispose();
    _ruang.dispose();
    super.dispose();
  }

  String _jam(TimeOfDay t, [String pisah = ':']) =>
      '${'${t.hour}'.padLeft(2, '0')}$pisah${'${t.minute}'.padLeft(2, '0')}';

  Future<void> _pilihJam(bool mulai) async {
    final t = await showTimePicker(
      context: context,
      initialTime: mulai ? _mulai : _selesai,
      builder: (ctx, child) =>
          MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (t == null || !mounted) return;
    setState(() => mulai ? _mulai = t : _selesai = t);
  }

  Future<void> _simpan() => _guard.run(() async {
        final e = _kelas.text.trim().isEmpty
            ? 'Isi nama kelas dulu.'
            : _jam(_selesai).compareTo(_jam(_mulai)) <= 0
                ? 'Jam selesai harus sesudah jam mulai.'
                : null;
        setState(() => _error = e);
        if (e != null || _ustadz == null) return;
        await widget.repo.saveJadwal(
          hariKe: _hari,
          jamMulai: _jam(_mulai),
          jamSelesai: _jam(_selesai),
          namaKelas: _kelas.text,
          ruangan: _ruang.text,
          ustadzUtamaId: _ustadz!,
        );
        if (mounted) Navigator.pop(context, true);
      });

  @override
  Widget build(BuildContext context) => Halaman(
        title: 'Tambah jadwal',
        actions: [Btn('Simpan', _simpan)],
        children: [
          Isian('Nama kelas', controller: _kelas, capitalization: TextCapitalization.sentences),
          const SizedBox(height: 16),
          const Tx('Hari', weight: w6),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, h) in namaHari.indexed) Pilihan(h, _hari == i + 1, () => setState(() => _hari = i + 1), padding: 12),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final (mulai, label, t) in [(true, 'Mulai', _mulai), (false, 'Selesai', _selesai)]) ...[
                if (!mulai) const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Tx(label, weight: w6),
                      const SizedBox(height: 8),
                      Btn(_jam(t, '.'), () => _pilihJam(mulai), line: true),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Isian('Tempat', controller: _ruang, capitalization: TextCapitalization.sentences),
          const SizedBox(height: 16),
          const Tx('Pengajar', weight: w6),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final u in _daftar)
                Pilihan(u['nama'] as String, _ustadz == u['id'], () => setState(() => _ustadz = u['id'] as int), padding: 12),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Tx(_error!, weight: w6, color: context.w.danger),
          ],
        ],
      );
}
