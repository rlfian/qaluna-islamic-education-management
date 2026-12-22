import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../data/surah_lookup.dart';
import '../../services/backup_sync_service.dart';
import '../../services/tpq_repository.dart';
import '../widgets/qaluna_widgets.dart';
import 'simak/simak_page.dart';
import 'ustadz_shell.dart' show artiNilai, terakhirSingkat;

class MentorShell extends StatefulWidget {
  final TpqRepository repo;
  final VoidCallback onSwitchRole;
  final String? initialMentorNama;

  const MentorShell({super.key, required this.repo, required this.onSwitchRole, this.initialMentorNama});

  @override
  State<MentorShell> createState() => _MentorShellState();
}

class _MentorShellState extends State<MentorShell> {
  int _tab = 0;
  bool _loading = true;
  Map<String, Object?>? _profile;
  List<Map<String, Object?>> _santriList = [];
  List<Map<String, Object?>> _ustadzList = [];
  List<Map<String, Object?>> _draftList = [];
  Map<int, Map<String, Object?>> _terakhir = {};
  final _guard = TapGuard();

  late final String _nama =
      (widget.initialMentorNama ?? '').trim().isEmpty ? 'Kakak pembantu' : widget.initialMentorNama!.trim();

  // Kept on disk: these drafts have no santri row yet, so SQLite cannot hold them.
  static const _tempDraftsKey = 'qaluna_mentor_temp_drafts_v1';
  List<Map<String, Object?>> _baru = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final profile = await widget.repo.getProfile();
      final santri = await widget.repo.listSantri(activeOnly: true);
      final ustadz = await widget.repo.listUstadz(activeOnly: true);
      final drafts = await widget.repo.listSetoran(statusVerifikasi: 'DRAFT');
      final terakhir = await widget.repo.latestSetoranBySantri();
      final raw = (await SharedPreferences.getInstance()).getString(_tempDraftsKey);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _santriList = santri;
        _ustadzList = ustadz;
        _draftList = drafts;
        _terakhir = terakhir;
        _baru = [for (final e in jsonDecode(raw ?? '[]') as List) Map<String, Object?>.from(e as Map)];
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _simpanBaru(List<Map<String, Object?>> isi) async {
    await (await SharedPreferences.getInstance()).setString(_tempDraftsKey, jsonEncode(isi));
    await _refresh();
  }

  String get _sapaan => _nama.toLowerCase().startsWith('kak') ? _nama : 'Kak $_nama';

  Future<void> _terimaDaftar() => _guard.run(() async {
        final files = await FilePicker.pickFiles();
        if (files.isEmpty || files.first.path == null) return;
        try {
          final out = await BackupSyncService.importTpqRoster(
              widget.repo.db, utf8.decode(await File(files.first.path!).readAsBytes()));
          await _refresh();
          if (mounted) kabarkan(context, '${out.santriCount} santri diperbarui');
        } catch (_) {
          if (mounted) {
            await showActionMessage(context, 'Berkas ini bukan daftar santri. Pilih berkas berakhiran .tpqroster dari HP ustadz.');
          }
        }
      });

  Future<void> _simak(Map<String, Object?> s) => _guard.run(() async {
        final id = s['id'] as int;
        // Drafts count too: they are newer than what the ustadz approved.
        final riwayat = [
          for (final r in await widget.repo.listSetoran(santriId: id))
            if (r['status_verifikasi'] != 'REJECTED') r,
        ];
        if (!mounted) return;
        final h = await buka<Object>(
          context,
          SimakPage(
            nama: s['nama'] as String,
            terakhir: terakhirSingkat(riwayat.firstOrNull),
            bacaan: Bacaan.berikutnya(riwayat, s['level_bacaan'] as String? ?? '',
                metodeUtama: _profile?['metode_bacaan_default'] as String? ?? 'IQRO'),
            pembantu: true,
          ),
        );
        if (h is! HasilSimak) return;
        final b = h.bacaan;
        final setoranId = await widget.repo.recordSetoran(
          santriId: id,
          metodeBacaan: b.metode,
          nomorSurat: b.ayat ? b.nomorSurat : null,
          suratAtauJilid: b.materi,
          ayatMulai: b.mulai,
          ayatSelesai: b.selesai,
          ayatAtauHalaman: b.capaian(),
          nilaiKelancaran: h.nilai,
          nilaiTajwid: h.tajwid,
          catatanUstadz: h.catatan,
          statusVerifikasi: 'DRAFT',
          pencatatNama: _sapaan,
        );
        await _tersimpan(s['nama'] as String, h.nilai, () async {
          await widget.repo.deleteSetoran(setoranId);
          await _refresh();
        });
      });

  Future<void> _tersimpan(String nama, String nilai, Future<void> Function() urungkan) async {
    await _refresh();
    if (!mounted) return;
    kabarkan(context, '${nama.split(' ').first} ${artiNilai(nilai)}, tersimpan', aksi: 'Urungkan', onAksi: urungkan);
  }

  Future<void> _adikBaru() => _guard.run(() async {
        final data = await buka<({String nama, String level})>(context, const _AdikBaruPage());
        if (data == null || !mounted) return;
        final h = await buka<Object>(
          context,
          SimakPage(nama: data.nama, terakhir: 'Setoran pertama', bacaan: Bacaan.berikutnya(const [], data.level), pembantu: true),
        );
        if (h is! HasilSimak) return;
        final uuid = const Uuid().v4();
        await _simpanBaru([
          ..._baru,
          {
            'sync_uuid': uuid,
            'santri_uuid': const Uuid().v4(),
            'is_new_santri': true,
            'temp_nama_santri': data.nama,
            'temp_level_bacaan': data.level,
            'tanggal_waktu': DateTime.now().toIso8601String(),
            'pencatat_nama': _sapaan,
            ..._isian(h),
          },
        ]);
        await _tersimpan(data.nama, h.nilai, () => _simpanBaru([for (final x in _baru) if (x['sync_uuid'] != uuid) x]));
      });

  static Map<String, Object?> _isian(HasilSimak h) => {
        'metode_bacaan': h.bacaan.metode,
        'nomor_surat': h.bacaan.nomorSurat,
        'surat_atau_jilid': h.bacaan.materi,
        'ayat_mulai': h.bacaan.mulai,
        'ayat_selesai': h.bacaan.selesai,
        'ayat_atau_halaman': h.bacaan.capaian(lulus: h.lulus),
        'is_lulus_tasmi': h.lulus ? 1 : 0,
        'nilai_kelancaran': h.nilai,
        'nilai_tajwid': h.tajwid,
        'catatan_ustadz': h.catatan,
      };

  Future<void> _ubah(Map<String, Object?> d) async {
    final baru = d['id'] == null;
    final nama = (baru ? d['temp_nama_santri'] : d['nama_santri']) as String;
    final h = await buka<Object>(context, PerbaikiPage(nama: nama, setoran: d, draf: true));
    if (h == null) return;
    if (baru) {
      await _simpanBaru([
        for (final x in _baru)
          if (x['sync_uuid'] != d['sync_uuid']) x else if (h is HasilSimak) {...x, ..._isian(h)},
      ]);
      return;
    }
    final id = d['id'] as int;
    if (h is HasilSimak) {
      await widget.repo.updateSetoran(
        setoranId: id,
        metodeBacaan: h.bacaan.metode,
        nomorSurat: h.bacaan.nomorSurat,
        suratAtauJilid: h.bacaan.materi,
        ayatMulai: h.bacaan.mulai,
        ayatSelesai: h.bacaan.selesai,
        ayatAtauHalaman: h.bacaan.capaian(lulus: h.lulus),
        isLulusTasmi: h.lulus,
        nilaiKelancaran: h.nilai,
        nilaiTajwid: h.tajwid,
        catatanUstadz: h.catatan,
      );
    } else {
      await widget.repo.deleteSetoran(id);
    }
    await _refresh();
  }

  Future<void> _kirim({required bool wa}) => _guard.run(() async {
        final uuid = {for (final s in _santriList) s['id'] as int: s['uuid'] as String};
        const kolom = [
          'sync_uuid', 'tanggal_waktu', 'metode_bacaan', 'nomor_surat', 'surat_atau_jilid', 'ayat_mulai', //
          'ayat_selesai', 'ayat_atau_halaman', 'is_lulus_tasmi', 'nilai_kelancaran', 'nilai_tajwid',
          'catatan_ustadz', 'pencatat_nama',
        ];
        final isi = <Map<String, Object?>>[
          for (final d in _draftList) {'santri_uuid': uuid[d['santri_id']], for (final k in kolom) k: d[k]},
          ..._baru,
        ];
        await bagikanBerkas(
          'qaluna_draf_${TpqRepository.todayYmd()}.tpqdraft',
          BackupSyncService.buildTpqDraftEnvelope(isi),
          wa
              ? "Assalamu'alaikum, ini ${isi.length} catatan setoran dari $_sapaan. Buka di QALUNA, menu Periksa."
              : 'Catatan setoran dari $_sapaan',
        );
      });

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _tab = 0);
        },
        child: Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _loading
                ? const [BilahJudul('Adik kelas'), Expanded(child: KerangkaMuat('Mengambil data santri'))]
                : _tab == 0
                    ? _adikKelas()
                    : _halamanKirim(),
          ),
          bottomNavigationBar: QalunaNavBar(
            currentIndex: _tab,
            onTap: (i) => setState(() => _tab = i),
            items: [
              (icon: Ikon.people, label: 'Adik kelas', badge: 0),
              (icon: Ikon.send, label: 'Kirim', badge: _draftList.length + _baru.length),
            ],
          ),
        ),
      );

  Widget _isi(List<Widget> children, {EdgeInsets padding = const EdgeInsets.fromLTRB(20, 0, 20, 24)}) =>
      Expanded(child: ListView(padding: padding, children: children));

  String get _ustadz => _ustadzList.length == 1 ? _ustadzList.first['nama'] as String : 'ustadz';

  List<Widget> _adikKelas() {
    final draf = <Object?, Map<String, Object?>>{};
    for (final d in _draftList) {
      draf.putIfAbsent(d['santri_id'], () => d);
    }
    return [
      BilahBeranda(
        title: "Assalamu'alaikum, $_sapaan",
        subtitle: _santriList.isEmpty ? 'Bantu $_ustadz menyimak' : 'Bantu $_ustadz menyimak ${_santriList.length} adik',
        right: AccountMenu(nama: _nama, onRefresh: _refresh, onLogout: widget.onSwitchRole),
      ),
      _isi(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), [
        if (_santriList.isEmpty)
          Kosong('Belum ada daftar adik', 'Minta berkas daftar santri dari HP ustadz, lalu terima di sini.',
              actions: [Btn('Terima daftar dari HP ustadz', _terimaDaftar)]),
        for (final s in _santriList)
          RuledRow(
            leading: BookCover(Jilid.fromLevel(s['level_bacaan'] as String?)),
            title: s['nama'] as String,
            subtitle: draf[s['id']] == null
                ? jilidDanLanjutan(s['level_bacaan'], _terakhir[s['id']])
                : '${isiSetoran(draf[s['id']]!)}, ${artiNilai(draf[s['id']]!['nilai_kelancaran'])}',
            padding: 8,
            onTap: () => _simak(s),
          ),
        const SizedBox(height: 20),
        Btn('Ada adik baru', _adikBaru, line: true, icon: Ikon.plus),
        if (_santriList.isNotEmpty) ...[
          const SizedBox(height: 8),
          Center(child: Tautan('Perbarui daftar dari HP ustadz', _terimaDaftar)),
        ],
      ]),
    ];
  }

  List<Widget> _halamanKirim() {
    final semua = [..._draftList, ..._baru];
    return [
      const BilahJudul('Kirim'),
      _isi([
        if (semua.isEmpty)
          const Kosong('Belum ada catatan', 'Simak adik kelas dulu. Catatannya terkumpul di sini.')
        else
          Tx.sub('${semua.length} catatan siap diperiksa $_ustadz.'),
        const SizedBox(height: 8),
        for (final d in semua)
          RuledRow(
            leading: BookCover(Jilid.fromLevel(
                KurikulumMateri.isQuranAyatBased(d['metode_bacaan'] as String) ? 'Juz 30' : d['surat_atau_jilid'] as String?)),
            title: d['id'] == null ? '${d['temp_nama_santri']}, adik baru' : d['nama_santri'] as String,
            subtitle: '${isiSetoran(d)}, ${artiNilai(d['nilai_kelancaran'])}',
            padding: 8,
            trailing: Tautan('Ubah', () => _ubah(d), rapat: true),
          ),
      ]),
      if (semua.isNotEmpty)
        AksiBawah(safeArea: false, children: [
          Btn('Kirim ke HP ustadz', () => _kirim(wa: false), icon: Ikon.send),
          Btn('Kirim lewat WA', () => _kirim(wa: true), line: true),
        ]),
    ];
  }
}

/// Name and book of a child who is not on the list yet.
class _AdikBaruPage extends StatefulWidget {
  const _AdikBaruPage();
  @override
  State<_AdikBaruPage> createState() => _AdikBaruPageState();
}

class _AdikBaruPageState extends State<_AdikBaruPage> {
  final _nama = TextEditingController();
  String _level = 'Iqro Jilid 1';
  String? _error;

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Halaman(
        title: 'Adik baru',
        actions: [
          Btn('Mulai simak', () {
            final n = _nama.text.trim();
            n.isEmpty
                ? setState(() => _error = 'Tulis nama adiknya dulu.')
                : Navigator.pop(context, (nama: n, level: _level));
          }),
        ],
        children: [
          Isian('Nama adik',
              controller: _nama,
              error: _error,
              autofocus: true,
              capitalization: TextCapitalization.words,
              help: 'Ustadz memasukkannya ke daftar santri nanti.'),
          const SizedBox(height: 16),
          const Tx('Sampai jilid berapa?', weight: w6),
          const SizedBox(height: 8),
          PilihJilid(value: _level, onChanged: (v) => setState(() => _level = v)),
        ],
      );
}
