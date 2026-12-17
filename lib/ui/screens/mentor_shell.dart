import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../data/surah_lookup.dart';
import '../../services/backup_sync_service.dart';
import '../../services/tpq_repository.dart';
import '../../theme/tpq_tokens.dart';
import '../widgets/qaluna_widgets.dart';

class MentorShell extends StatefulWidget {
  final TpqRepository repo;
  final VoidCallback onSwitchRole;
  final String? initialMentorNama;

  const MentorShell({
    super.key,
    required this.repo,
    required this.onSwitchRole,
    this.initialMentorNama,
  });

  @override
  State<MentorShell> createState() => _MentorShellState();
}

class _MentorShellState extends State<MentorShell> {
  int _tab = 0;
  bool _loading = true;
  Map<String, Object?>? _profile;
  List<Map<String, Object?>> _santriList = [];
  List<Map<String, Object?>> _draftList = [];

  int? _selectedSantriId;
  bool _isTempNewSantri = false;
  final _tempNamaCtrl = TextEditingController();
  final _mentorNamaCtrl = TextEditingController(text: 'Kakak Mentor');
  String _metode = 'IQRO';
  int? _nomorSurat;
  String _suratAtauJilid = 'Iqro Jilid 1';
  int _ayatMulai = 1;
  int _ayatSelesai = 5;
  String _kelancaran = 'LANCAR';
  String _tajwid = 'B+';

  // Kept on disk: these drafts have no santri row yet, so SQLite cannot hold them.
  static const _tempDraftsKey = 'qaluna_mentor_temp_drafts_v1';
  final List<Map<String, Object?>> _unsyncedTempDrafts = [];

  Future<void> _loadTempDrafts() async {
    final raw = (await SharedPreferences.getInstance()).getString(_tempDraftsKey);
    if (raw == null || !mounted) return;
    setState(() => _unsyncedTempDrafts
      ..clear()
      ..addAll((jsonDecode(raw) as List).map((e) => Map<String, Object?>.from(e as Map))));
  }

  int? get _maxAyat =>
      KurikulumMateri.isQuranAyatBased(_metode) && _nomorSurat != null
          ? SurahLookup.byNomor(_nomorSurat!)?.jumlahAyat
          : null;

  Future<void> _editRange() async {
    final r = await showRangeDialog(context, mulai: _ayatMulai, selesai: _ayatSelesai, max: _maxAyat);
    if (r == null || !mounted) return;
    setState(() {
      _ayatMulai = r.mulai;
      _ayatSelesai = r.selesai;
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialMentorNama != null && widget.initialMentorNama!.isNotEmpty) {
      _mentorNamaCtrl.text = widget.initialMentorNama!;
    }
    _refresh();
    _loadTempDrafts();
  }

  @override
  void dispose() {
    _tempNamaCtrl.dispose();
    _mentorNamaCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final profile = await widget.repo.getProfile();
      final santri = await widget.repo.listSantri(activeOnly: true);
      final drafts = await widget.repo.listSetoran(statusVerifikasi: 'DRAFT');
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _santriList = santri;
        _draftList = drafts;
        if (_selectedSantriId == null && santri.isNotEmpty) {
          _selectedSantriId = santri.first['id'] as int;
        }
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _importRoster() async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return;
    final pf = files.first;
    if (pf.path == null) return;
    final ({int ustadzCount, int santriCount}) out;
    try {
      final bytes = await File(pf.path!).readAsBytes();
      out = await BackupSyncService.importTpqRoster(widget.repo.db, utf8.decode(bytes));
    } catch (_) {
      if (mounted) await showActionMessage(context, 'File ini bukan roster .tpqroster yang valid.');
      return;
    }
    await _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Roster diimpor: ${out.santriCount} santri, ${out.ustadzCount} ustadz'),
      ),
    );
  }

  Future<void> _saveDraft() async {
    final capaian = KurikulumMateri.isQuranAyatBased(_metode)
        ? 'ayat $_ayatMulai-$_ayatSelesai'
        : 'hal. $_ayatMulai-$_ayatSelesai';

    if (_isTempNewSantri) {
      if (_tempNamaCtrl.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Masukkan nama santri baru terlebih dahulu')),
        );
        return;
      }
      _unsyncedTempDrafts.add({
        'sync_uuid': const Uuid().v4(),
        'santri_uuid': const Uuid().v4(),
        'is_new_santri': true,
        'temp_nama_santri': _tempNamaCtrl.text.trim(),
        'tanggal_waktu': DateTime.now().toIso8601String(),
        'metode_bacaan': _metode,
        'nomor_surat': _nomorSurat,
        'surat_atau_jilid': _suratAtauJilid,
        'ayat_mulai': _ayatMulai,
        'ayat_selesai': _ayatSelesai,
        'ayat_atau_halaman': capaian,
        'is_lulus_tasmi': 0,
        'nilai_kelancaran': _kelancaran,
        'nilai_tajwid': _tajwid,
        'pencatat_nama': _mentorNamaCtrl.text.trim(),
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tempDraftsKey, jsonEncode(_unsyncedTempDrafts));
      if (!mounted) return;
      _tempNamaCtrl.clear();
      setState(() => _tab = 2);
      return;
    }

    if (_selectedSantriId == null) {
      await showActionMessage(context, 'Belum ada santri yang dipilih. Tambahkan atau pilih santri terlebih dahulu.');
      return;
    }
    await widget.repo.recordSetoran(
      santriId: _selectedSantriId!,
      metodeBacaan: _metode,
      nomorSurat: KurikulumMateri.isQuranAyatBased(_metode) ? _nomorSurat : null,
      suratAtauJilid: _suratAtauJilid,
      ayatMulai: _ayatMulai,
      ayatSelesai: _ayatSelesai,
      ayatAtauHalaman: capaian,
      nilaiKelancaran: _kelancaran,
      nilaiTajwid: _tajwid,
      statusVerifikasi: 'DRAFT',
      pencatatNama: _mentorNamaCtrl.text.trim(),
    );
    await _refresh();
    if (mounted) setState(() => _tab = 2);
  }

  Future<void> _exportDraftPackage() async {
    final santriMap = {for (final s in _santriList) s['id'] as int: s['uuid'] as String};
    final payloads = <Map<String, Object?>>[
      ..._draftList.map((d) => {
            'sync_uuid': d['sync_uuid'],
            'santri_uuid': santriMap[d['santri_id'] as int],
            'tanggal_waktu': d['tanggal_waktu'],
            'metode_bacaan': d['metode_bacaan'],
            'nomor_surat': d['nomor_surat'],
            'surat_atau_jilid': d['surat_atau_jilid'],
            'ayat_mulai': d['ayat_mulai'],
            'ayat_selesai': d['ayat_selesai'],
            'ayat_atau_halaman': d['ayat_atau_halaman'],
            'is_lulus_tasmi': d['is_lulus_tasmi'],
            'nilai_kelancaran': d['nilai_kelancaran'],
            'nilai_tajwid': d['nilai_tajwid'],
            'catatan_ustadz': d['catatan_ustadz'],
            'pencatat_nama': d['pencatat_nama'],
          }),
      ..._unsyncedTempDrafts,
    ];
    if (payloads.isEmpty) return;

    final envelope = BackupSyncService.buildTpqDraftEnvelope(payloads);
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'qaluna_draf_${TpqRepository.todayYmd()}.tpqdraft'));
    await file.writeAsString(envelope);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Draf Setoran Santri Senior (.tpqdraft)',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final namaTpq = (_profile?['nama_tpq'] as String?) ?? 'TPQ Digital';
    return Scaffold(
      body: Column(
        children: [
          QalunaHeader(
            title: 'Mentor • ${_mentorNamaCtrl.text}',
            subtitle: 'Kode Lembaga: ${(_profile?['kode_tpq'] as String?) ?? 'LOKAL'} • QALUNA',
            institutionBadge: namaTpq,
            roleLabel: 'Keluar',
            onSwitchRole: widget.onSwitchRole,
          ),
          QalunaOverlapBody(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : switch (_tab) {
                    0 => _buildS1Beranda(),
                    1 => _buildS2Simak(),
                    _ => _buildS3KirimUstadz(),
                  },
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Adik Kelas'),
          NavigationDestination(icon: Icon(Icons.record_voice_over_outlined), label: 'Simak Draf'),
          NavigationDestination(icon: Icon(Icons.send_to_mobile), label: 'Kirim Ustadz'),
        ],
      ),
    );
  }

  Widget _buildS1Beranda() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        OutlinedButton.icon(
          onPressed: _importRoster,
          icon: const Icon(Icons.download_for_offline_outlined),
          label: const Text('Impor Daftar Santri dari HP Ustadz (.tpqroster)'),
        ),
        const SizedBox(height: 12),
        if (_santriList.isEmpty)
          const EmptyStateCard(
            icon: Icons.group_outlined,
            title: 'Belum Ada Daftar Adik Kelas',
            message: 'Impor berkas .tpqroster dari Ustadz atau tambahkan entri santri baru sementara di tab Simak Draf.',
          )
        else
          ..._santriList.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(s['nama'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(s['level_bacaan'] as String),
                    trailing: ElevatedButton(
                      onPressed: () => setState(() {
                        _selectedSantriId = s['id'] as int;
                        _isTempNewSantri = false;
                        _tab = 1;
                      }),
                      child: const Text('Simak'),
                    ),
                  ),
                ),
              )),
      ],
    );
  }

  Widget _buildS2Simak() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _mentorNamaCtrl,
            decoration: const InputDecoration(labelText: 'Nama Kakak Pembantu'),
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Santri Baru Belum Ada di Roster?'),
            value: _isTempNewSantri,
            onChanged: (v) => setState(() => _isTempNewSantri = v),
          ),
          if (_isTempNewSantri)
            TextField(
              controller: _tempNamaCtrl,
              decoration: const InputDecoration(labelText: 'Nama Santri Baru Sementara'),
            )
          else if (_santriList.isNotEmpty)
            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _selectedSantriId,
              decoration: const InputDecoration(labelText: 'Pilih Adik Kelas'),
              items: _santriList
                  .map((s) => DropdownMenuItem(value: s['id'] as int, child: Text(s['nama'] as String)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedSantriId = v),
            ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              title: Text('${KurikulumMateri.labelMetode(_metode)} • $_suratAtauJilid'),
              subtitle: Text(
                '${_maxAyat == null ? 'Halaman' : 'Ayat'} $_ayatMulai sampai $_ayatSelesai (ketuk untuk ubah)',
              ),
              onTap: _editRange,
              trailing: TextButton(
                onPressed: () async {
                  final picked = await showMateriPickerSheet(context, initialMetode: _metode);
                  if (picked != null) {
                    setState(() {
                      _metode = picked.metodeBacaan;
                      _nomorSurat = picked.nomorSurat;
                      _suratAtauJilid = picked.suratAtauJilid;
                      _ayatMulai = 1;
                      _ayatSelesai = (_maxAyat ?? 5).clamp(1, 5);
                    });
                  }
                },
                child: const Text('Pilih'),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: KurikulumMateri.nilaiKelancaran.map((n) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: ChoiceChip(
                    label: Center(child: Text(n)),
                    selected: _kelancaran == n,
                    onSelected: (_) => setState(() => _kelancaran = n),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveDraft,
              icon: const Icon(Icons.save_as),
              label: const Text('Simpan Sebagai Draf (Menunggu Ustadz)'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildS3KirimUstadz() {
    final totalDrafts = _draftList.length + _unsyncedTempDrafts.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: TPQTokens.surfaceSoftBlue,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              'Ada $totalDrafts catatan draf siap dikirim ke HP Ustadz Utama (.tpqdraft tervalidasi SHA-256).',
              style: const TextStyle(fontWeight: FontWeight.w700, color: TPQTokens.brandInfoBlue),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: totalDrafts == 0 ? null : _exportDraftPackage,
          icon: const Icon(Icons.share),
          label: const Text('Kirim Berkas .tpqdraft ke HP Ustadz'),
        ),
        const SizedBox(height: 16),
        ..._draftList.map((d) => Card(
              child: ListTile(
                title: Text('${d['nama_santri']} • ${d['surat_atau_jilid']}'),
                subtitle: Text('${d['ayat_atau_halaman']} • ${d['nilai_kelancaran']}'),
                trailing: const StatusBadge(text: 'DRAFT'),
              ),
            )),
        ..._unsyncedTempDrafts.map((d) => Card(
              child: ListTile(
                title: Text('${d['temp_nama_santri']} (Baru) • ${d['surat_atau_jilid']}'),
                subtitle: Text('${d['ayat_atau_halaman']} • ${d['nilai_kelancaran']}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: TPQTokens.brandCoralText),
                  tooltip: 'Hapus draf ini',
                  onPressed: () async {
                    setState(() => _unsyncedTempDrafts.remove(d));
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString(_tempDraftsKey, jsonEncode(_unsyncedTempDrafts));
                  },
                ),
              ),
            )),
      ],
    );
  }
}
