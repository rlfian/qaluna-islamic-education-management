import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/surah_lookup.dart';
import '../../services/backup_sync_service.dart';
import '../../services/report_pdf_service.dart';
import '../../services/tpq_repository.dart';
import '../../services/wa_service.dart';
import '../../theme/tpq_tokens.dart';
import '../widgets/qaluna_icons.dart';
import '../widgets/qaluna_widgets.dart';

class UstadzShell extends StatefulWidget {
  final TpqRepository repo;
  final VoidCallback onSwitchRole;
  final int? initialUstadzId;
  final String? initialUstadzNama;

  const UstadzShell({
    super.key,
    required this.repo,
    required this.onSwitchRole,
    this.initialUstadzId,
    this.initialUstadzNama,
  });

  @override
  State<UstadzShell> createState() => _UstadzShellState();
}

class _UstadzShellState extends State<UstadzShell> {
  int _tab = 0;
  bool _loading = true;
  Map<String, Object?>? _profile;
  List<Map<String, Object?>> _santriList = [];
  List<Map<String, Object?>> _ustadzList = [];
  List<Map<String, Object?>> _draftList = [];
  List<Map<String, Object?>> _recentSetoran = [];
  List<Map<String, Object?>> _murajaahQueue = [];
  Map<int, String> _presensiMap = {};

  // U3 Form state (one-handed)
  int? _selectedSantriId;
  int? _selectedUstadzId;
  String _antreanSearch = '';
  String _metode = 'TAHFIDZ_BARU';
  int? _nomorSurat = 78;
  String _suratAtauJilid = 'An-Naba';
  int _ayatMulai = 1;
  int _ayatSelesai = 5;
  bool _isLulusTasmi = false;
  String _kelancaran = 'LANCAR';
  String _tajwid = 'A';
  final _catatanCtrl = TextEditingController();

  // Audio recorder (FR-03)
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  String? _recordedAudioPath;

  @override
  void initState() {
    super.initState();
    _selectedUstadzId = widget.initialUstadzId;
    _refresh();
  }

  @override
  void dispose() {
    _catatanCtrl.dispose();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final profile = await widget.repo.getProfile();
      final santri = await widget.repo.listSantri(activeOnly: true);
      final ustadz = await widget.repo.listUstadz(activeOnly: true);
      final drafts = await widget.repo.listSetoran(statusVerifikasi: 'DRAFT');
      final recent = await widget.repo.listSetoran(statusVerifikasi: 'VERIFIED', limit: 30);
      final murajaah = await widget.repo.listWajibMurajaahHariIni();
      final presensi = await widget.repo.getPresensiByTanggal(TpqRepository.todayYmd());

      if (!mounted) return;
      setState(() {
        _profile = profile;
        _santriList = santri;
        _ustadzList = ustadz;
        _draftList = drafts;
        _recentSetoran = recent;
        _murajaahQueue = murajaah;
        _presensiMap = {
          for (final s in santri)
            s['id'] as int: presensi[s['id'] as int] ?? 'HADIR',
        };
        if (_selectedSantriId == null && santri.isNotEmpty) {
          _selectedSantriId = santri.first['id'] as int;
        }
        if (_selectedUstadzId == null && ustadz.isNotEmpty) {
          _selectedUstadzId = ustadz.first['id'] as int;
        }
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _applyAutoPrefill(int santriId) async {
    final pre = await widget.repo.getAutoPrefillForSantri(santriId);
    if (!mounted || pre == null) return;
    setState(() {
      _metode = (pre['metode_bacaan'] as String?) ?? _metode;
      _nomorSurat = pre['nomor_surat'] as int?;
      _suratAtauJilid = (pre['surat_atau_jilid'] as String?) ?? _suratAtauJilid;
      _ayatMulai = (pre['ayat_mulai'] as int?) ?? 1;
      _ayatSelesai = (pre['ayat_selesai'] as int?) ?? (_ayatMulai + 4);
      _tajwid = (pre['nilai_tajwid'] as String?) ?? 'B+';
      _isLulusTasmi = false;
    });
  }

  Future<void> _toggleRecordAudio() async {
    if (_isRecording) {
      final path = await _recorder.stop();
      setState(() {
        _isRecording = false;
        _recordedAudioPath = path;
      });
      return;
    }
    if (!await _recorder.hasPermission()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Izin mikrofon diperlukan untuk merekam suara tasmi\'')),
        );
      }
      return;
    }
    final dir = await getTemporaryDirectory();
    final outPath = p.join(dir.path, 'tasmi_${DateTime.now().millisecondsSinceEpoch}.m4a');
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 32000,
        numChannels: 1,
        sampleRate: 22050,
      ),
      path: outPath,
    );
    setState(() => _isRecording = true);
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

  void _changeSelesai(int delta) {
    final max = _maxAyat ?? 9999;
    setState(() {
      _ayatSelesai = (_ayatSelesai + delta).clamp(_ayatMulai, max < _ayatMulai ? _ayatMulai : max);
    });
  }

  final _guard = TapGuard();

  Future<void> _submitSetoran({required bool sendWa}) => _guard.run(() => _doSubmitSetoran(sendWa: sendWa));

  Future<void> _doSubmitSetoran({required bool sendWa}) async {
    if (_selectedSantriId == null) {
      await showActionMessage(context, 'Belum ada santri yang dipilih. Tambahkan atau pilih santri terlebih dahulu.');
      return;
    }
    final santri = _santriList.firstWhere((s) => s['id'] == _selectedSantriId);
    final ustadzName = _ustadzList.isNotEmpty
        ? (_ustadzList.firstWhere(
            (u) => u['id'] == _selectedUstadzId,
            orElse: () => _ustadzList.first,
          )['nama'] as String)
        : 'Ustadz';

    final capaian = KurikulumMateri.isQuranAyatBased(_metode)
        ? 'ayat $_ayatMulai-$_ayatSelesai${_isLulusTasmi ? " (Lulus Tasmi')" : ""}'
        : 'hal. $_ayatMulai-$_ayatSelesai';

    final setoranId = await widget.repo.recordSetoran(
      santriId: _selectedSantriId!,
      ustadzId: _selectedUstadzId,
      metodeBacaan: _metode,
      nomorSurat: KurikulumMateri.isQuranAyatBased(_metode) ? _nomorSurat : null,
      suratAtauJilid: _suratAtauJilid,
      ayatMulai: _ayatMulai,
      ayatSelesai: _ayatSelesai,
      ayatAtauHalaman: capaian,
      isLulusTasmi: _isLulusTasmi,
      nilaiKelancaran: _kelancaran,
      nilaiTajwid: _tajwid,
      catatanUstadz: _catatanCtrl.text,
      audioPath: _recordedAudioPath,
      pencatatNama: ustadzName,
    );

    if (sendWa) {
      final namaTpq = (_profile?['nama_tpq'] as String?) ?? 'TPQ Digital';
      final linkWeb = ReportPdfService.buildRaporWebUrl(
        appsScriptBaseUrl: _profile?['rapor_apps_script_url'] as String?,
        kodeAksesRapor: santri['kode_akses_rapor'] as String,
      );
      final msg = WaService.buildSetoranMessage(
        namaTpq: namaTpq,
        namaSantri: santri['nama'] as String,
        materi: '$_suratAtauJilid ($capaian)',
        nilai: '$_kelancaran (Tajwid $_tajwid)',
        catatan: _catatanCtrl.text,
        customTemplate: _profile?['template_wa_setoran'] as String?,
        linkRaporWeb: linkWeb,
      );
      await widget.repo.markWaTerkirim(setoranId);
      final opened = await WaService.openWhatsAppChat(santri['no_wa_wali'] as String?, msg);
      if (!opened && mounted) {
        await Clipboard.setData(ClipboardData(text: msg));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Setoran tersimpan. Nomor WA kosong atau WhatsApp tidak dapat dibuka, pesan disalin.')),
        );
      }
    }

    _catatanCtrl.clear();
    _recordedAudioPath = null;
    await _refresh();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Setoran ${santri['nama']} tersimpan')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final namaTpq = (_profile?['nama_tpq'] as String?) ?? 'TPQ Digital';
    return Scaffold(
      body: Column(
        children: [
          QalunaHeader(
            title: 'Ustadz • ${widget.initialUstadzNama ?? "Penyimak"}',
            subtitle: 'Kode Lembaga: ${(_profile?['kode_tpq'] as String?) ?? 'LOKAL'} • QALUNA',
            institutionBadge: namaTpq,
            roleLabel: 'Keluar',
            onSwitchRole: widget.onSwitchRole,
            actions: [
              IconButton(
                onPressed: _refresh,
                icon: const Icon(Icons.refresh, color: Colors.white),
              ),
            ],
          ),
          QalunaOverlapBody(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : switch (_tab) {
                    0 => _buildU1Antrean(),
                    1 => _buildU2AbsenCepat(),
                    2 => _buildU3CatatMengaji(),
                    3 => _buildU4PeriksaPembantu(),
                    _ => _buildU5MurajaahKoreksi(),
                  },
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.queue), label: 'Antrean'),
          const NavigationDestination(icon: Icon(Icons.fact_check_outlined), label: 'Absen'),
          const NavigationDestination(icon: Icon(Icons.edit_note), label: 'Simak'),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _draftList.isNotEmpty,
              label: Text('${_draftList.length}'),
              child: const Icon(Icons.pending_actions),
            ),
            label: 'Pembantu',
          ),
          const NavigationDestination(icon: Icon(Icons.replay), label: 'Murajaah'),
        ],
      ),
    );
  }

  // ==================== U1 ANTREAN MENGAJI ====================
  Widget _buildU1Antrean() {
    if (_santriList.isEmpty) {
      return const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: EmptyStateCard(
          icon: Icons.people_outline,
          title: 'Belum Ada Santri',
          message: 'Tambahkan santri melalui peran Kepala TPQ untuk mulai menyimak.',
        ),
      );
    }
    final q = _antreanSearch.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _santriList
        : _santriList
            .where((s) => (s['nama'] as String).toLowerCase().contains(q))
            .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextFormField(
            initialValue: _antreanSearch,
            decoration: const InputDecoration(
              hintText: 'Cari nama santri...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _antreanSearch = v),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final s = filtered[idx];
              final sid = s['id'] as int;
              final statusPresensi = _presensiMap[sid] ?? 'HADIR';
              return Card(
                child: ListTile(
                  title: Text(s['nama'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${s['level_bacaan']} • Tajwid: ${s['nilai_tajwid_terakhir']} • $statusPresensi'),
                  trailing: ElevatedButton(
                    onPressed: () async {
                      setState(() {
                        _selectedSantriId = sid;
                        _tab = 2;
                      });
                      await _applyAutoPrefill(sid);
                    },
                    child: const Text('Simak'),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ==================== U2 ABSEN CEPAT 1 KELAS ====================
  Widget _buildU2AbsenCepat() {
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _santriList.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final s = _santriList[idx];
              final sid = s['id'] as int;
              final cur = _presensiMap[sid] ?? 'HADIR';
              return Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(s['nama'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: 'HADIR', label: Text('H')),
                          ButtonSegment(value: 'IZIN', label: Text('I')),
                          ButtonSegment(value: 'SAKIT', label: Text('S')),
                          ButtonSegment(value: 'ALFA', label: Text('A')),
                        ],
                        selected: {cur},
                        onSelectionChanged: (val) {
                          setState(() => _presensiMap[sid] = val.first);
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                await widget.repo.saveBatchPresensi(TpqRepository.todayYmd(), _presensiMap);
                await _refresh();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Presensi 1 kelas tersimpan')),
                );
              },
              icon: const Icon(Icons.save),
              label: const Text('Simpan Absen Hari Ini'),
            ),
          ),
        ),
      ],
    );
  }

  // ==================== U3 CATAT MENGAJI (1 TANGAN) ====================
  Widget _buildU3CatatMengaji() {
    if (_santriList.isEmpty) {
      return const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: EmptyStateCard(
          icon: Icons.edit_note,
          title: 'Belum Ada Santri',
          message: 'Tambahkan data santri terlebih dahulu.',
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _selectedSantriId,
                  decoration: const InputDecoration(labelText: 'Pilih Santri (Auto-Prefill)'),
                  items: _santriList
                      .map((s) => DropdownMenuItem(value: s['id'] as int, child: Text(s['nama'] as String)))
                      .toList(),
                  onChanged: (v) async {
                    if (v == null) return;
                    setState(() => _selectedSantriId = v);
                    await _applyAutoPrefill(v);
                  },
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    title: Text(
                      '${KurikulumMateri.labelMetode(_metode)} • $_suratAtauJilid',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      '${_maxAyat == null ? 'Halaman' : 'Ayat'} $_ayatMulai sampai $_ayatSelesai (ketuk untuk ubah)',
                    ),
                    onTap: _editRange,
                    trailing: TextButton(
                      onPressed: () async {
                        final picked = await showMateriPickerSheet(
                          context,
                          initialMetode: _metode,
                        );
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
                      child: const Text('Ganti Materi'),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (_metode == 'TAHFIDZ_BARU')
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Lulus Tasmi\' Penuh Surat Ini'),
                    value: _isLulusTasmi,
                    onChanged: (v) => setState(() => _isLulusTasmi = v),
                  ),
                TextField(
                  controller: _catatanCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Ustadz untuk Wali (Opsional)',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _toggleRecordAudio,
                      icon: _isRecording
                          ? const Icon(Icons.stop, color: TPQTokens.brandCoralText)
                          : const QalunaVectorIcon(QalunaIconName.icRekamSuara, size: 20),
                      label: Text(
                        _isRecording
                            ? 'Stop Rekam'
                            : (_recordedAudioPath != null ? 'Rekam Ulang' : 'Rekam Tasmi\''),
                      ),
                    ),
                    if (_recordedAudioPath != null && !_isRecording) ...[
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => SharePlus.instance.share(
                          ShareParams(files: [XFile(_recordedAudioPath!)], text: 'Rekaman tasmi\' QALUNA'),
                        ),
                        icon: const Icon(Icons.share, size: 18),
                        label: const Text('Bagikan'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        // Bottom 1/3 One-Handed Thumb Zone
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: TPQTokens.surfaceCard,
            border: Border(top: BorderSide(color: TPQTokens.borderCard)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  for (final (label, delta) in const [('-1', -1), ('+1', 1), ('+5', 5), ('+10', 10)]) ...[
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: () => _changeSelesai(delta),
                        child: Text(label),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  DropdownButton<String>(
                    value: _tajwid,
                    items: KurikulumMateri.nilaiTajwid
                        .map((t) => DropdownMenuItem(value: t, child: Text('Tajwid $t')))
                        .toList(),
                    onChanged: (v) => setState(() => _tajwid = v ?? 'B+'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: KurikulumMateri.nilaiKelancaran.map((n) {
                  final sel = n == _kelancaran;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        label: Center(child: Text(n)),
                        selected: sel,
                        onSelected: (_) => setState(() => _kelancaran = n),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _submitSetoran(sendWa: false),
                      child: const Text('Simpan'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () => _submitSetoran(sendWa: true),
                      icon: const QalunaVectorIcon(QalunaIconName.icWhatsappKirim, size: 20),
                      label: const Text('Simpan & Kirim WA'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== U4 PERIKSA CATATAN PEMBANTU ====================
  Widget _buildU4PeriksaPembantu() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _importDraftFile,
              icon: const Icon(Icons.file_open_outlined),
              label: const Text('Impor Berkas .tpqdraft dari HP Pembantu'),
            ),
          ),
        ),
        Expanded(
          child: _draftList.isEmpty
              ? const SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: EmptyStateCard(
                    icon: Icons.verified_outlined,
                    title: 'Semua Catatan Pembantu Sudah Diperiksa',
                    message: 'Draf setoran dari Santri Senior akan muncul di sini sebelum masuk ke Rapor Wali.',
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _draftList.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final d = _draftList[idx];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${d['nama_santri']} • ${d['surat_atau_jilid']} (${d['ayat_atau_halaman']})',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Dicatat oleh: ${d['pencatat_nama']} • ${d['nilai_kelancaran']} (${d['nilai_tajwid']})',
                              style: const TextStyle(fontSize: 12, color: TPQTokens.textMuted),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () async {
                                    await widget.repo.verifyDraftSetoran(
                                      d['id'] as int,
                                      approve: true,
                                      ustadzId: _selectedUstadzId,
                                    );
                                    await _refresh();
                                  },
                                  icon: const Icon(Icons.check, size: 18),
                                  label: const Text('Verifikasi'),
                                ),
                                OutlinedButton(
                                  onPressed: () async {
                                    await widget.repo.verifyDraftSetoran(
                                      d['id'] as int,
                                      approve: false,
                                      ustadzId: _selectedUstadzId,
                                    );
                                    await _refresh();
                                  },
                                  child: const Text(
                                    'Tolak',
                                    style: TextStyle(color: TPQTokens.brandCoralText),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _importDraftFile() async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return;
    final pf = files.first;
    if (pf.path == null) return;
    final List<Map<String, dynamic>> drafts;
    try {
      final bytes = await File(pf.path!).readAsBytes();
      drafts = BackupSyncService.parseAndVerifyTpqDraft(utf8.decode(bytes));
    } catch (_) {
      if (mounted) await showActionMessage(context, 'File ini bukan draf .tpqdraft yang valid.');
      return;
    }
    var out = await widget.repo.importTpqDrafts(drafts);

    // Handle temporary new santri from mentor device
    if (out.unresolvedNewSantri.isNotEmpty && mounted) {
      final resolutions = <String, int>{};
      for (final d in out.unresolvedNewSantri) {
        final sUuid = d['santri_uuid'] as String;
        final choice = await showDialog<int>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('Santri Baru: ${d['temp_nama_santri'] ?? 'Tanpa Nama'}'),
            content: const Text(
              'Santri ini belum ada di roster utama. Buat sebagai santri baru?',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, 0), child: const Text('Lewati')),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, -1),
                child: const Text('Buat Santri Baru'),
              ),
            ],
          ),
        );
        if (choice != null && choice != 0) {
          resolutions[sUuid] = choice;
        }
      }
      if (resolutions.isNotEmpty) {
        out = await widget.repo.importTpqDrafts(drafts, newSantriResolution: resolutions);
      }
    }

    await _refresh();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impor draf: ${out.imported} masuk, ${out.skipped} duplikat dilewati')),
      );
    }
  }

  // ==================== U5 PERLU DIULANG & KOREKSI (D8) ====================
  Widget _buildU5MurajaahKoreksi() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Wajib Murajaah Hari Ini (Spaced Repetition)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        if (_murajaahQueue.isEmpty)
          const EmptyStateCard(
            icon: Icons.check_circle_outline,
            title: 'Tidak Ada Jadwal Murajaah Jatuh Tempo',
            message: 'Surat yang lulus tasmi\' akan muncul otomatis pada interval 3, 7, 14, dan 30 hari.',
          )
        else
          ..._murajaahQueue.map((m) => Card(
                child: ListTile(
                  leading: const Icon(Icons.replay_circle_filled, color: TPQTokens.brandCoralText),
                  title: Text('${m['nama_santri']} • ${m['nama_surat']}'),
                  subtitle: Text('Jatuh tempo: ${m['jadwal_murajaah_berikutnya']} (Interval ${m['interval_hari']} hari)'),
                  trailing: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _selectedSantriId = m['santri_id'] as int;
                        _metode = 'MURAJAAH';
                        _nomorSurat = m['nomor_surat'] as int;
                        _suratAtauJilid = m['nama_surat'] as String;
                        _tab = 2;
                      });
                    },
                    child: const Text('Uji'),
                  ),
                ),
              )),
        const Divider(height: 28),
        const Text('Koreksi / Batalkan Setoran Terakhir', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        ..._recentSetoran.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  title: Text('${r['nama_santri']} • ${r['surat_atau_jilid']}'),
                  subtitle: Text('${r['ayat_atau_halaman']} • ${r['nilai_kelancaran']} (${r['nilai_tajwid']})'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: TPQTokens.brandInfoBlue),
                        tooltip: 'Ubah Setoran',
                        onPressed: () => _showEditSetoranDialog(r),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: TPQTokens.brandCoralText),
                        tooltip: 'Batalkan Setoran',
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Batalkan Setoran Ini?'),
                              content: const Text(
                                'Status hafalan surat dan nilai tajwid santri akan dihitung ulang otomatis dari riwayat tersisa.',
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Tutup')),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Batalkan & Hitung Ulang'),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await widget.repo.deleteSetoran(r['id'] as int);
                            await _refresh();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            )),
      ],
    );
  }

  Future<void> _showEditSetoranDialog(Map<String, Object?> r) async {
    final mulaiCtrl = TextEditingController(text: '${r['ayat_mulai'] ?? 1}');
    final selesaiCtrl = TextEditingController(text: '${r['ayat_selesai'] ?? 5}');
    final catCtrl = TextEditingController(text: (r['catatan_ustadz'] as String?) ?? '');
    var kelancaran = r['nilai_kelancaran'] as String;
    var tajwid = r['nilai_tajwid'] as String;
    var lulusTasmi = (r['is_lulus_tasmi'] as int? ?? 0) == 1;
    final metode = r['metode_bacaan'] as String;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: Text('Ubah Setoran ${r['nama_santri']}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${r['surat_atau_jilid']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: mulaiCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Mulai'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: selesaiCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Selesai'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: kelancaran,
                  decoration: const InputDecoration(labelText: 'Kelancaran'),
                  items: KurikulumMateri.nilaiKelancaran
                      .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                      .toList(),
                  onChanged: (v) => setDState(() => kelancaran = v ?? kelancaran),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: tajwid,
                  decoration: const InputDecoration(labelText: 'Tajwid'),
                  items: KurikulumMateri.nilaiTajwid
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) => setDState(() => tajwid = v ?? tajwid),
                ),
                if (metode == 'TAHFIDZ_BARU')
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Lulus Tasmi\''),
                    value: lulusTasmi,
                    onChanged: (v) => setDState(() => lulusTasmi = v),
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(labelText: 'Catatan Ustadz'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                final m = int.tryParse(mulaiCtrl.text.trim()) ?? 0;
                final s = int.tryParse(selesaiCtrl.text.trim()) ?? 0;
                final nomor = r['nomor_surat'] as int?;
                final problem = rangeProblem(
                  m,
                  s,
                  KurikulumMateri.isQuranAyatBased(metode) && nomor != null
                      ? SurahLookup.byNomor(nomor)?.jumlahAyat
                      : null,
                );
                if (problem != null) {
                  await showActionMessage(ctx, problem);
                  return;
                }
                final capaian = KurikulumMateri.isQuranAyatBased(metode)
                    ? 'ayat $m-$s${lulusTasmi ? " (Lulus Tasmi')" : ""}'
                    : 'hal. $m-$s';
                await widget.repo.updateSetoran(
                  setoranId: r['id'] as int,
                  metodeBacaan: metode,
                  nomorSurat: r['nomor_surat'] as int?,
                  suratAtauJilid: r['surat_atau_jilid'] as String,
                  ayatMulai: m,
                  ayatSelesai: s,
                  ayatAtauHalaman: capaian,
                  isLulusTasmi: lulusTasmi,
                  nilaiKelancaran: kelancaran,
                  nilaiTajwid: tajwid,
                  catatanUstadz: catCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                await _refresh();
              },
              child: const Text('Simpan Perubahan'),
            ),
          ],
        ),
      ),
    );
  }
}
