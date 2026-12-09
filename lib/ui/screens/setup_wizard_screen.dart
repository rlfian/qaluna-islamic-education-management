import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../../data/surah_lookup.dart';
import '../../services/tpq_repository.dart';
import '../../theme/tpq_tokens.dart';

enum QalunaRole { kepala, ustadz, wali, mentor }

/// D1 Quick Setup Wizard 3 Langkah + Pemilih Peran
class SetupWizardScreen extends StatefulWidget {
  final TpqRepository repo;
  final void Function(QalunaRole role) onCompleted;

  const SetupWizardScreen({
    super.key,
    required this.repo,
    required this.onCompleted,
  });

  @override
  State<SetupWizardScreen> createState() => _SetupWizardScreenState();
}

class _SetupWizardScreenState extends State<SetupWizardScreen> {
  int _step = 0;
  bool _saving = false;
  QalunaRole _selectedRole = QalunaRole.kepala;

  final _namaTpqCtrl = TextEditingController(text: 'TPQ Al-Ikhlas');
  final _namaKepalaCtrl = TextEditingController();
  final _alamatCtrl = TextEditingController();
  String _metodeDefault = 'IQRO';

  final _ustadzCtrl = TextEditingController(text: 'Ustadz Utama');
  final _santriNamaCtrl = TextEditingController();
  final _waliNamaCtrl = TextEditingController();
  final _waliWaCtrl = TextEditingController();
  String _santriLevel = 'Iqro Jilid 1';
  int _addedSantriCount = 0;

  final _nominalInfaqCtrl = TextEditingController(text: '100000');

  @override
  void dispose() {
    _namaTpqCtrl.dispose();
    _namaKepalaCtrl.dispose();
    _alamatCtrl.dispose();
    _ustadzCtrl.dispose();
    _santriNamaCtrl.dispose();
    _waliNamaCtrl.dispose();
    _waliWaCtrl.dispose();
    _nominalInfaqCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveStep1() async {
    if (_namaTpqCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      await widget.repo.upsertProfile(
        namaTpq: _namaTpqCtrl.text,
        namaKepalaTpq: _namaKepalaCtrl.text,
        alamat: _alamatCtrl.text,
        metodeBacaanDefault: _metodeDefault,
        nominalInfaqDefault: int.tryParse(_nominalInfaqCtrl.text) ?? 100000,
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
    if (_santriNamaCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      await widget.repo.saveSantri(
        nama: _santriNamaCtrl.text,
        namaWali: _waliNamaCtrl.text.isEmpty ? 'Wali Santri' : _waliNamaCtrl.text,
        noWaWali: _waliWaCtrl.text,
        levelBacaan: _santriLevel,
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

  Future<void> _loadDemoData() async {
    setState(() => _saving = true);
    try {
      await widget.repo.loadSampleDemoData();
      if (mounted) widget.onCompleted(_selectedRole);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _finishWizard() async {
    setState(() => _saving = true);
    try {
      await widget.repo.upsertProfile(
        namaTpq: _namaTpqCtrl.text,
        namaKepalaTpq: _namaKepalaCtrl.text,
        alamat: _alamatCtrl.text,
        metodeBacaanDefault: _metodeDefault,
        nominalInfaqDefault: int.tryParse(_nominalInfaqCtrl.text) ?? 0,
      );
      if (mounted) widget.onCompleted(_selectedRole);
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
                      'Setup cepat 2 menit • Langkah ${_step + 1} dari 3',
                      style: const TextStyle(color: TPQTokens.textOnHeaderSub, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_step == 0) ...[
                const Text(
                  '1. Profil TPQ & Peran Utama',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _namaTpqCtrl,
                  decoration: const InputDecoration(labelText: 'Nama TPQ / Rumah Tahfidz'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _namaKepalaCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Kepala TPQ (untuk Rapor & Piagam)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _ustadzCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Ustadz / Penyimak Pertama'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _metodeDefault,
                  decoration: const InputDecoration(labelText: 'Metode Bacaan Utama'),
                  items: KurikulumMateri.metodeUtama
                      .map((m) => DropdownMenuItem(value: m, child: Text(KurikulumMateri.labelMetode(m))))
                      .toList(),
                  onChanged: (v) => setState(() => _metodeDefault = v ?? 'IQRO'),
                ),
                const SizedBox(height: 16),
                const Text('Masuk Sebagai:', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Kepala / Admin'),
                      selected: _selectedRole == QalunaRole.kepala,
                      onSelected: (_) => setState(() => _selectedRole = QalunaRole.kepala),
                    ),
                    ChoiceChip(
                      label: const Text('Ustadz Penyimak'),
                      selected: _selectedRole == QalunaRole.ustadz,
                      onSelected: (_) => setState(() => _selectedRole = QalunaRole.ustadz),
                    ),
                    ChoiceChip(
                      label: const Text('Wali Santri'),
                      selected: _selectedRole == QalunaRole.wali,
                      onSelected: (_) => setState(() => _selectedRole = QalunaRole.wali),
                    ),
                    ChoiceChip(
                      label: const Text('Santri Senior'),
                      selected: _selectedRole == QalunaRole.mentor,
                      onSelected: (_) => setState(() => _selectedRole = QalunaRole.mentor),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _saveStep1,
                    child: const Text('Lanjut Tambah Santri'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : _loadDemoData,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Muat Data Contoh (Siap Coba)'),
                  ),
                ),
              ] else if (_step == 1) ...[
                Text(
                  '2. Tambah Santri ($_addedSantriCount tersimpan)',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _santriNamaCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Santri'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _waliNamaCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Ayah / Bunda / Wali'),
                ),
                const SizedBox(height: 12),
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
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: _santriLevel,
                  decoration: const InputDecoration(labelText: 'Level Bacaan Awal'),
                  onChanged: (v) => _santriLevel = v,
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
                      child: const Text('Mulai Gunakan QALUNA'),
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
