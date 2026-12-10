import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../../data/surah_lookup.dart';
import '../../services/auth_service.dart';
import '../../services/backup_sync_service.dart';
import '../../services/cloud_sync_service.dart';
import '../../services/tpq_repository.dart';
import '../../theme/tpq_tokens.dart';
import 'login_screen.dart';

/// Production 3-step Setup Wizard + Restore .tpqbak + Mentor Roster Import.
class SetupWizardScreen extends StatefulWidget {
  final TpqRepository repo;
  final void Function(LoginSession session) onCompleted;
  final VoidCallback onRestoredNeedLogin;

  const SetupWizardScreen({
    super.key,
    required this.repo,
    required this.onCompleted,
    required this.onRestoredNeedLogin,
  });

  @override
  State<SetupWizardScreen> createState() => _SetupWizardScreenState();
}

class _SetupWizardScreenState extends State<SetupWizardScreen> {
  int _step = 0;
  bool _saving = false;
  String? _errorMsg;

  final _namaTpqCtrl = TextEditingController();
  final _namaKepalaCtrl = TextEditingController();
  final _alamatCtrl = TextEditingController();
  final _ustadzCtrl = TextEditingController();
  final _pinKepalaCtrl = TextEditingController();
  final _pinConfirmCtrl = TextEditingController();
  String _metodeDefault = 'IQRO';

  final _santriNamaCtrl = TextEditingController();
  final _waliNamaCtrl = TextEditingController();
  final _waliWaCtrl = TextEditingController();
  final _santriLevelCtrl = TextEditingController(text: 'Iqro Jilid 1');
  int _addedSantriCount = 0;

  final _nominalInfaqCtrl = TextEditingController(text: '0');

  @override
  void dispose() {
    _namaTpqCtrl.dispose();
    _namaKepalaCtrl.dispose();
    _alamatCtrl.dispose();
    _ustadzCtrl.dispose();
    _pinKepalaCtrl.dispose();
    _pinConfirmCtrl.dispose();
    _santriNamaCtrl.dispose();
    _waliNamaCtrl.dispose();
    _waliWaCtrl.dispose();
    _santriLevelCtrl.dispose();
    _nominalInfaqCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveStep1() async {
    final namaTpq = _namaTpqCtrl.text.trim();
    final pin = _pinKepalaCtrl.text.trim();
    final confirm = _pinConfirmCtrl.text.trim();

    if (namaTpq.isEmpty) {
      setState(() => _errorMsg = 'Nama TPQ / Rumah Tahfidz wajib diisi.');
      return;
    }
    if (pin.length < 4 || pin.length > 6 || int.tryParse(pin) == null) {
      setState(() => _errorMsg = 'PIN Kepala TPQ harus 4–6 digit angka.');
      return;
    }
    if (pin != confirm) {
      setState(() => _errorMsg = 'Konfirmasi PIN Kepala tidak sama.');
      return;
    }

    setState(() {
      _errorMsg = null;
      _saving = true;
    });
    try {
      await AuthService.setKepalaPin(pin);
      await widget.repo.upsertProfile(
        namaTpq: namaTpq,
        namaKepalaTpq: _namaKepalaCtrl.text.trim(),
        alamat: _alamatCtrl.text.trim(),
        metodeBacaanDefault: _metodeDefault,
        nominalInfaqDefault: int.tryParse(_nominalInfaqCtrl.text.trim()) ?? 0,
      );
      final existingUstadz = await widget.repo.listUstadz();
      if (existingUstadz.isEmpty && _ustadzCtrl.text.trim().isNotEmpty) {
        await widget.repo.saveUstadz(nama: _ustadzCtrl.text.trim());
      }
      if (mounted) setState(() => _step = 1);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addQuickSantri() async {
    if (_santriNamaCtrl.text.trim().isEmpty) {
      setState(() => _errorMsg = 'Nama santri tidak boleh kosong.');
      return;
    }
    setState(() {
      _errorMsg = null;
      _saving = true;
    });
    try {
      await widget.repo.saveSantri(
        nama: _santriNamaCtrl.text,
        namaWali: _waliNamaCtrl.text.trim().isEmpty ? 'Wali Santri' : _waliNamaCtrl.text,
        noWaWali: _waliWaCtrl.text,
        levelBacaan: _santriLevelCtrl.text.trim().isEmpty
            ? 'Iqro Jilid 1'
            : _santriLevelCtrl.text,
      );
      _santriNamaCtrl.clear();
      _waliNamaCtrl.clear();
      _waliWaCtrl.clear();
      setState(() => _addedSantriCount++);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Santri berhasil ditambahkan')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickContactForWali() async {
    final granted = await FlutterContacts.requestPermission(readonly: true);
    if (!granted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Izin kontak diperlukan untuk memilih nomor wali')),
        );
      }
      return;
    }
    final contact = await FlutterContacts.openExternalPick();
    if (contact != null) {
      final full = await FlutterContacts.getContact(contact.id);
      setState(() {
        _waliNamaCtrl.text = full?.displayName ?? contact.displayName;
        if (full != null && full.phones.isNotEmpty) {
          _waliWaCtrl.text = full.phones.first.number;
        }
      });
    }
  }

  Future<void> _importCsv() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'txt'],
    );
    if (files.isEmpty) return;
    final pf = files.first;
    if (pf.path == null) return;
    final bytes = await File(pf.path!).readAsBytes();
    final csv = utf8.decode(bytes);
    final imported = await widget.repo.importCsvSantri(csv);
    setState(() => _addedSantriCount += imported.imported);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Impor CSV: ${imported.imported} masuk, ${imported.skippedDuplicates} duplikat dilewati',
          ),
        ),
      );
    }
  }

  Future<void> _restoreFromBak() async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty || files.first.path == null) return;
    final raw = utf8.decode(await File(files.first.path!).readAsBytes());

    if (!mounted) return;
    final passCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pulihkan Cadangan .tpqbak'),
        content: TextField(
          controller: passCtrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Sandi / Passphrase Cadangan'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Pulihkan')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await BackupSyncService.restoreEncryptedTpqBak(
        widget.repo.db,
        bakJsonContent: raw,
        passphrase: passCtrl.text.trim(),
      );
      if (mounted) widget.onRestoredNeedLogin();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memulihkan cadangan: $e')),
        );
      }
    }
  }

  Future<void> _setupAsMentorDevice() async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty || files.first.path == null) return;
    try {
      final raw = utf8.decode(await File(files.first.path!).readAsBytes());
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final namaTpq = (map['nama_tpq'] as String?) ?? 'TPQ Digital';
      await BackupSyncService.importTpqRoster(widget.repo.db, raw);
      await widget.repo.upsertProfile(namaTpq: namaTpq);
      if (mounted) {
        widget.onCompleted(const LoginSession(role: QalunaRole.mentor, mentorNama: 'Kakak Pembantu'));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengimpor .tpqroster: $e')),
        );
      }
    }
  }

  Future<void> _finishWizard() async {
    setState(() => _saving = true);
    try {
      await widget.repo.upsertProfile(
        namaTpq: _namaTpqCtrl.text.trim(),
        namaKepalaTpq: _namaKepalaCtrl.text.trim(),
        alamat: _alamatCtrl.text.trim(),
        metodeBacaanDefault: _metodeDefault,
        nominalInfaqDefault: int.tryParse(_nominalInfaqCtrl.text.trim()) ?? 0,
      );
      final savedProfile = await widget.repo.getProfile();
      if (CloudSyncService.isConfigured &&
          CloudSyncService.client?.auth.currentUser != null &&
          savedProfile != null) {
        try {
          await CloudSyncService.registerNewTpqInCloud(
            kodeTpq: (savedProfile['kode_tpq'] as String?) ?? 'QAL-NEW',
            namaTpq: _namaTpqCtrl.text.trim(),
            namaKepala: _namaKepalaCtrl.text.trim(),
            alamat: _alamatCtrl.text.trim(),
            metodeDefault: _metodeDefault,
            nominalInfaqDefault: int.tryParse(_nominalInfaqCtrl.text.trim()) ?? 0,
          );
          await CloudSyncService.syncLocalToCloud(widget.repo);
        } catch (_) {}
      }
      if (mounted) {
        widget.onCompleted(LoginSession(
          role: QalunaRole.kepala,
          tpqKode: savedProfile?['kode_tpq'] as String?,
          googleEmail: CloudSyncService.client?.auth.currentUser?.email,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: TPQTokens.brandEmeraldDeep,
                  borderRadius: BorderRadius.circular(TPQTokens.radiusCard),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'QALUNA',
                      style: TextStyle(
                        color: TPQTokens.brandGoldFab,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Islamic Education Management System',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Aktivasi Lembaga Baru • Langkah ${_step + 1} dari 3',
                      style: const TextStyle(color: TPQTokens.textOnHeaderSub, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (_errorMsg != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: TPQTokens.surfaceSoftCoral,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _errorMsg!,
                    style: const TextStyle(
                      color: TPQTokens.brandCoralText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (_step == 0) ...[
                const Text(
                  '1. Profil Lembaga & PIN Kepala TPQ',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _namaTpqCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama TPQ / Rumah Tahfidz *',
                    hintText: 'Contoh: TPQ Al-Ikhlas',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _namaKepalaCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Kepala TPQ (untuk Rapor & Piagam)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _alamatCtrl,
                  decoration: const InputDecoration(labelText: 'Alamat / Lokasi TPQ'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _ustadzCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Ustadz / Penyimak Utama',
                    hintText: 'Contoh: Ust. Ahmad Fauzan',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _metodeDefault,
                  decoration: const InputDecoration(labelText: 'Metode Bacaan Utama'),
                  items: KurikulumMateri.metodeUtama
                      .map((m) => DropdownMenuItem(value: m, child: Text(KurikulumMateri.labelMetode(m))))
                      .toList(),
                  onChanged: (v) => setState(() => _metodeDefault = v ?? 'IQRO'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _pinKepalaCtrl,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        maxLength: 6,
                        decoration: const InputDecoration(labelText: 'Buat PIN Kepala (4-6 digit) *'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _pinConfirmCtrl,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        maxLength: 6,
                        decoration: const InputDecoration(labelText: 'Ulangi PIN *'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _saveStep1,
                    child: const Text('Simpan & Lanjut Tambah Santri'),
                  ),
                ),
                const Divider(height: 28),
                const Text(
                  'Sudah punya data sebelumnya?',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: TPQTokens.textMuted),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _restoreFromBak,
                        icon: const Icon(Icons.restore),
                        label: const Text('Pulihkan .tpqbak'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _setupAsMentorDevice,
                        icon: const Icon(Icons.group_work_outlined),
                        label: const Text('Impor .tpqroster'),
                      ),
                    ),
                  ],
                ),
              ] else if (_step == 1) ...[
                Text(
                  '2. Tambah Data Santri ($_addedSantriCount tersimpan)',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _santriNamaCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Santri *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _waliNamaCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Ayah / Bunda / Wali'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _waliWaCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Nomor WA Wali (08... / 628...)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _pickContactForWali,
                      icon: const Icon(Icons.contacts),
                      label: const Text('Kontak'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _santriLevelCtrl,
                  decoration: const InputDecoration(labelText: 'Level Bacaan Awal'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _saving ? null : _addQuickSantri,
                        icon: const Icon(Icons.person_add),
                        label: const Text('Simpan Santri'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: _importCsv,
                      icon: const Icon(Icons.upload_file),
                      label: const Text('CSV'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => setState(() => _step = 0),
                      child: const Text('Kembali'),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () => setState(() => _step = 2),
                      child: const Text('Lanjut Pengaturan Infaq'),
                    ),
                  ],
                ),
              ] else ...[
                const Text(
                  '3. Pengaturan Infaq Bulanan',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nominalInfaqCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal Infaq Bulanan Standar (Rp)',
                    helperText: 'Isi 0 jika TPQ gratis / tanpa iuran bulanan',
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => setState(() => _step = 1),
                      child: const Text('Kembali'),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: _saving ? null : _finishWizard,
                      child: const Text('Selesai & Masuk QALUNA'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
