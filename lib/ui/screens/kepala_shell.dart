import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/auth_service.dart';
import '../../services/backup_sync_service.dart';
import '../../services/qris_service.dart';
import '../../services/cloud_sync_service.dart';
import '../../services/contact_picker_service.dart';
import '../../services/tpq_repository.dart';
import '../../services/wa_service.dart';
import '../../theme/tpq_tokens.dart';
import '../widgets/qaluna_icons.dart';
import '../widgets/qaluna_widgets.dart';

class KepalaShell extends StatefulWidget {
  final TpqRepository repo;
  final VoidCallback onSwitchRole;

  const KepalaShell({
    super.key,
    required this.repo,
    required this.onSwitchRole,
  });

  @override
  State<KepalaShell> createState() => _KepalaShellState();
}

class _KepalaShellState extends State<KepalaShell> {
  int _tab = 0;
  bool _loading = true;
  bool _financeUnlocked = false;
  Map<String, Object?>? _profile;
  DashboardKpi? _kpi;
  List<Map<String, Object?>> _santriList = [];
  List<Map<String, Object?>> _ustadzList = [];
  List<Map<String, Object?>> _tagihanList = [];
  List<Map<String, Object?>> _kasList = [];
  ({int totalMasuk, int totalKeluar, int saldo}) _kasSummary =
      (totalMasuk: 0, totalKeluar: 0, saldo: 0);
  List<Map<String, Object?>> _sesiHariIni = [];

  int _a2SubTab = 0; // 0 = Santri, 1 = Ustadz
  String _santriQuery = '';
  String _infaqQuery = '';
  bool _onlyUnpaid = false;
  final _guard = TapGuard();

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final profile = await widget.repo.getProfile();
      final kpi = await widget.repo.getDashboardKpi();
      final santri = await widget.repo.listSantri(activeOnly: true);
      final ustadz = await widget.repo.listUstadz(activeOnly: true);
      final tagihan = await widget.repo.listTagihan(
        onlyUnpaid: _onlyUnpaid,
        queryDigit: _infaqQuery,
      );
      final kas = await widget.repo.listKas();
      final kasSum = await widget.repo.getKasSummary();
      final sesi = await widget.repo.listSesiByTanggal(TpqRepository.todayYmd());
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _kpi = kpi;
        _santriList = santri;
        _ustadzList = ustadz;
        _tagihanList = tagihan;
        _kasList = kas;
        _kasSummary = kasSum;
        _sesiHariIni = sesi;
        if ((profile?['app_lock_enabled'] as int? ?? 0) == 0) {
          _financeUnlocked = true;
        }
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _unlockFinance() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPinHash = prefs.getString('qaluna_app_lock_pin_hash');

    try {
      final auth = LocalAuthentication();
      final supported = await auth.isDeviceSupported();
      if (supported) {
        final ok = await auth.authenticate(
          localizedReason: 'Buka menu Keuangan & Pengaturan QALUNA',
          options: const AuthenticationOptions(biometricOnly: false),
        );
        if (ok) {
          setState(() => _financeUnlocked = true);
          return;
        }
      }
    } catch (_) {}

    if (!mounted) return;
    if (savedPinHash == null) {
      setState(() => _financeUnlocked = true);
      return;
    }

    final pinCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kunci Keuangan TPQ'),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          decoration: const InputDecoration(labelText: 'Masukkan PIN Bendahara'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              final h = sha256.convert(utf8.encode(pinCtrl.text.trim())).toString();
              Navigator.pop(ctx, h == savedPinHash);
            },
            child: const Text('Buka'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      setState(() => _financeUnlocked = true);
    } else if (ok == false && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PIN tidak cocok')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final namaTpq = (_profile?['nama_tpq'] as String?) ?? 'TPQ Digital';
    final appLocked = ((_profile?['app_lock_enabled'] as int?) ?? 0) == 1 && !_financeUnlocked;

    return Scaffold(
      body: Column(
        children: [
          QalunaHeader(
            title: 'Assalamu\'alaikum, ${(_profile?['nama_kepala_tpq'] as String?)?.isNotEmpty == true ? _profile!['nama_kepala_tpq'] : 'Kepala TPQ'}',
            subtitle: 'Kode Lembaga: ${(_profile?['kode_tpq'] as String?) ?? 'LOKAL'} • QALUNA',
            institutionBadge: namaTpq,
            roleLabel: 'Keluar',
            onSwitchRole: widget.onSwitchRole,
            actions: [
              IconButton(
                onPressed: _refresh,
                icon: const Icon(Icons.refresh, color: Colors.white),
                tooltip: 'Muat ulang',
              ),
            ],
          ),
          QalunaOverlapBody(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : switch (_tab) {
                    0 => _buildA1Beranda(),
                    1 => _buildA2AnakGuru(),
                    2 => appLocked ? _buildLockedGate() : _buildA3Infaq(),
                    3 => appLocked ? _buildLockedGate() : _buildA4Kas(),
                    _ => appLocked ? _buildLockedGate() : _buildA5JadwalCadangan(),
                  },
          ),
        ],
      ),
      bottomNavigationBar: QalunaFigcraftBottomBar(
        currentIndex: _tab == 0 ? 0 : (_tab == 3 ? 2 : (_tab == 4 ? 3 : 1)),
        onTap: (i) {
          setState(() {
            _tab = switch (i) {
              0 => 0,
              1 => 1,
              2 => 3,
              _ => 4,
            };
          });
        },
        onCenterFabTap: () => _showQuickFabActions(),
        items: const [
          (icon: Icons.home_outlined, label: 'Beranda'),
          (icon: Icons.people_outline, label: 'Santri'),
          (icon: Icons.account_balance_wallet_outlined, label: 'Catat Kas'),
          (icon: Icons.shield_outlined, label: 'Cadangan'),
        ],
      ),
    );
  }

  Future<void> _showQuickFabActions() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Tambah & Aksi Cepat', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.person_add, color: TPQTokens.brandGreenText),
                title: const Text('Tambah Anak / Santri Baru'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showD2FormSantri();
                },
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long, color: TPQTokens.brandInfoBlue),
                title: const Text('Tagihan Infaq & Cek Transfer'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _tab = 2);
                },
              ),
              ListTile(
                leading: const Icon(Icons.account_balance_wallet, color: TPQTokens.brandAmberText),
                title: const Text('Catat Pemasukan / Belanja Kas'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showD4CatatKas();
                },
              ),
              ListTile(
                leading: const Icon(Icons.group_add, color: TPQTokens.brandGreenText),
                title: const Text('Undang Ustadz & Wali Santri'),
                subtitle: const Text('Bagikan Kode Lembaga & cara bergabung'),
                onTap: () {
                  Navigator.pop(ctx);
                  _shareInvite();
                },
              ),
              ListTile(
                leading: const Icon(Icons.cloud_sync, color: TPQTokens.brandInfoBlue),
                title: const Text('Sinkronkan Cloud Sekarang'),
                subtitle: Text(CloudSyncService.isLoggedIn
                    ? 'Kirim data & ambil setoran dari HP Ustadz'
                    : 'Masuk Google di halaman login untuk mengaktifkan'),
                onTap: () {
                  Navigator.pop(ctx);
                  _syncCloudNow();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLockedGate() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyStateCard(
          icon: Icons.lock_outline,
          title: 'Halaman Dilindungi Kunci TPQ',
          message: 'Ketuk tombol di bawah untuk membuka menu Keuangan atau Pengaturan dengan biometrik / PIN.',
          actionLabel: 'Buka Kunci',
          onAction: _unlockFinance,
        ),
      ),
    );
  }

  // ==================== A1 BERANDA KEPALA ====================
  Widget _buildA1Beranda() {
    final kpi = _kpi!;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (kpi.isHariLiburTpq)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: TPQTokens.surfaceSoftGold,
                borderRadius: BorderRadius.circular(TPQTokens.radiusCard),
                border: Border.all(color: TPQTokens.brandGoldFab),
              ),
              child: const Row(
                children: [
                  Icon(Icons.celebration, color: TPQTokens.brandAmberText),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Hari ini ditandai sebagai Hari Libur TPQ. Tidak ada peringatan kelas kosong.',
                      style: TextStyle(fontWeight: FontWeight.w700, color: TPQTokens.brandAmberText),
                    ),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              Expanded(
                child: KpiCard(
                  label: 'Santri Hadir Hari Ini',
                  value: '${kpi.santriHadir}/${kpi.totalSantriAktif}',
                  icon: Icons.how_to_reg,
                  customIcon: const QalunaVectorIcon(QalunaIconName.icKpiHadir, size: 20),
                  bgColor: TPQTokens.surfaceSoftEmerald,
                  accentColor: TPQTokens.brandGreenText,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: KpiCard(
                  label: 'Setoran Hari Ini',
                  value: '${kpi.setoranHariIni}',
                  badge: kpi.draftMenunggu > 0 ? '${kpi.draftMenunggu} DRAFT' : null,
                  icon: Icons.menu_book,
                  customIcon: const QalunaVectorIcon(QalunaIconName.icKpiMengaji, size: 20),
                  bgColor: TPQTokens.surfaceSoftBlue,
                  accentColor: TPQTokens.brandInfoBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: KpiCard(
                  label: 'Infaq Lunas Bulan Ini',
                  value: '${kpi.infaqLunas}/${kpi.infaqTotal}',
                  icon: Icons.payments_outlined,
                  customIcon: const QalunaVectorIcon(QalunaIconName.icKpiInfaq, size: 20),
                  bgColor: TPQTokens.surfaceSoftGold,
                  accentColor: TPQTokens.brandAmberText,
                  onTap: () => setState(() => _tab = 2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: KpiCard(
                  label: 'Kelas Kosong',
                  value: '${kpi.kelasKosong}',
                  icon: Icons.warning_amber_rounded,
                  customIcon: const QalunaVectorIcon(QalunaIconName.icKpiKelasKosong, size: 20),
                  bgColor: kpi.kelasKosong > 0 ? TPQTokens.surfaceSoftCoral : TPQTokens.surfaceCard,
                  accentColor: kpi.kelasKosong > 0 ? TPQTokens.brandCoralText : TPQTokens.textMuted,
                  onTap: () => setState(() => _tab = 4),
                ),
              ),
            ],
          ),
          if (kpi.kelasKosongList.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Peringatan Kelas Kosong', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            ...kpi.kelasKosongList.map((k) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.warning_amber, color: TPQTokens.brandCoralText),
                    title: Text('${k['jam_mulai']} • ${k['nama_kelas']}'),
                    subtitle: Text('Ustadz ${k['nama_ustadz']} izin — belum ada pengganti'),
                    trailing: ElevatedButton(
                      onPressed: () => _showD5PilihPengganti(k),
                      child: const Text('Pengganti'),
                    ),
                  ),
                )),
          ],
          const SizedBox(height: 16),
          const Text('Menu Utama Pengurus', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          FigcraftMenuRow(
            title: 'Data Anak & Guru',
            subtitle: 'Tambah santri, atur PIN guru & impor CSV',
            icon: Icons.people_outline,
            customIcon: const QalunaVectorIcon(QalunaIconName.icKontakHp, size: 24),
            iconBg: TPQTokens.surfaceSoftBlue,
            iconFg: TPQTokens.brandInfoBlue,
            onTap: () => setState(() => _tab = 1),
          ),
          const SizedBox(height: 8),
          FigcraftMenuRow(
            title: 'Tagihan Infaq & Transfer',
            subtitle: 'Pengingat WA, QRIS & tandai lunas 1 ketuk',
            icon: Icons.payments_outlined,
            customIcon: const QalunaVectorIcon(QalunaIconName.icQrisScan, size: 24),
            iconBg: TPQTokens.surfaceSoftEmerald,
            iconFg: TPQTokens.brandGreenText,
            onTap: () => setState(() => _tab = 2),
          ),
          const SizedBox(height: 8),
          FigcraftMenuRow(
            title: 'Buku Uang Kas TPQ',
            subtitle: 'Catat pemasukan & belanja operasional TPQ',
            icon: Icons.menu_book_outlined,
            customIcon: const QalunaVectorIcon(QalunaIconName.icBukuKas, size: 24),
            iconBg: TPQTokens.surfaceSoftGold,
            iconFg: TPQTokens.brandAmberText,
            onTap: () => setState(() => _tab = 3),
          ),
          const SizedBox(height: 8),
          FigcraftMenuRow(
            title: 'Jadwal, Libur & Upload QRIS',
            subtitle: 'Atur libur, unggah gambar QRIS & cadangan',
            icon: Icons.calendar_month_outlined,
            customIcon: const QalunaVectorIcon(QalunaIconName.icLiburTpq, size: 24),
            iconBg: TPQTokens.surfaceSoftBlue,
            iconFg: TPQTokens.brandEmeraldDeep,
            onTap: () => setState(() => _tab = 4),
          ),
        ],
      ),
    );
  }

  // ==================== A2 ANAK, GURU & TARIF ====================
  Widget _buildA2AnakGuru() {
    final sq = _santriQuery.trim().toLowerCase();
    final filteredSantri = sq.isEmpty
        ? _santriList
        : _santriList
            .where((s) => (s['nama'] as String).toLowerCase().contains(sq))
            .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text('Santri (${_santriList.length})'),
                      selected: _a2SubTab == 0,
                      onSelected: (_) => setState(() => _a2SubTab = 0),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('Ustadz (${_ustadzList.length})'),
                      selected: _a2SubTab == 1,
                      onSelected: (_) => setState(() => _a2SubTab = 1),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: _importCsvFromA2,
                      icon: const Icon(Icons.upload_file),
                      tooltip: 'Impor CSV Santri',
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _a2SubTab == 0 ? _showD2FormSantri() : _showFormUstadz(),
                      icon: const Icon(Icons.add),
                      label: Text(_a2SubTab == 0 ? 'Anak' : 'Guru'),
                    ),
                  ],
                ),
              ),
              if (_a2SubTab == 0) ...[
                const SizedBox(height: 8),
                TextFormField(
                  initialValue: _santriQuery,
                  decoration: const InputDecoration(
                    hintText: 'Cari nama santri...',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => _santriQuery = v),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: _a2SubTab == 0
              ? (filteredSantri.isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: EmptyStateCard(
                        icon: Icons.school_outlined,
                        title: _santriList.isEmpty ? 'Belum Ada Santri Aktif' : 'Santri Tidak Ditemukan',
                        message: 'Tambahkan santri satu per satu atau impor file CSV.',
                        actionLabel: 'Tambah Santri',
                        onAction: () => _showD2FormSantri(),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredSantri.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, idx) {
                        final s = filteredSantri[idx];
                        final kode = s['kode_unik_infaq'];
                        return Card(
                          child: ListTile(
                            title: Text(
                              s['nama'] as String,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${s['level_bacaan']} • Wali: ${s['nama_wali']} (${WaService.formatWaDisplay(s['no_wa_wali'] as String?)})',
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                StatusBadge(
                                  text: kode != null ? 'Kode #$kode' : (s['status_infaq'] as String),
                                  background: kode != null ? TPQTokens.surfaceSoftGold : TPQTokens.surfaceSoftGray,
                                  foreground: kode != null ? TPQTokens.brandAmberText : TPQTokens.textMuted,
                                ),
                              ],
                            ),
                            onTap: () => _showD2FormSantri(existing: s),
                          ),
                        );
                      },
                    ))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _ustadzList.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final u = _ustadzList[idx];
                    return Card(
                      child: ListTile(
                        title: Text(u['nama'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          '${u['spesialisasi'] ?? 'Pengajar'} • ${WaService.formatWaDisplay(u['no_wa'] as String?)}',
                        ),
                        onTap: () => _showFormUstadz(existing: u),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _importCsvFromA2() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'txt'],
    );
    if (files.isEmpty) return;
    final pf = files.first;
    if (pf.path == null) return;
    final ({int imported, int skippedDuplicates}) out;
    try {
      final bytes = await File(pf.path!).readAsBytes();
      out = await widget.repo.importCsvSantri(utf8.decode(bytes));
    } catch (_) {
      if (mounted) await showActionMessage(context, 'File CSV tidak dapat dibaca. Pilih file .csv yang benar.');
      return;
    }
    await _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Impor CSV: ${out.imported} masuk, ${out.skippedDuplicates} duplikat')),
    );
  }

  Future<void> _showD2FormSantri({Map<String, Object?>? existing}) async {
    final namaCtrl = TextEditingController(text: existing?['nama'] as String? ?? '');
    final waliCtrl = TextEditingController(text: existing?['nama_wali'] as String? ?? '');
    final waCtrl = TextEditingController(text: existing?['no_wa_wali'] as String? ?? '');
    final levelCtrl = TextEditingController(text: existing?['level_bacaan'] as String? ?? 'Iqro Jilid 1');
    final khususCtrl = TextEditingController(
      text: (existing?['nominal_infaq_khusus'] as int?)?.toString() ?? '',
    );
    final pinCtrl = TextEditingController(text: existing?['pin_rapor'] as String? ?? '');
    var statusInfaq = existing?['status_infaq'] as String? ?? 'REGULER';
    var tagihBulanIni = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  existing == null ? 'Tambah Santri Baru' : 'Ubah Data Santri',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                TextField(controller: namaCtrl, decoration: const InputDecoration(labelText: 'Nama Santri')),
                const SizedBox(height: 10),
                TextField(controller: waliCtrl, decoration: const InputDecoration(labelText: 'Nama Wali')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: waCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Nomor WA Wali (08... / 628...)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () async {
                        try {
                          final c = await ContactPickerService.pickPhone();
                          if (c == null) return;
                          setModalState(() {
                            if (waliCtrl.text.isEmpty) waliCtrl.text = c.name;
                            waCtrl.text = c.phone;
                          });
                        } catch (_) {
                          if (ctx.mounted) {
                            await showActionMessage(ctx, 'Kontak tidak dapat dibuka. Ketik nomor WA secara manual.');
                          }
                        }
                      },
                      child: const Text('Kontak'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: levelCtrl, decoration: const InputDecoration(labelText: 'Level Bacaan')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: statusInfaq,
                  decoration: const InputDecoration(labelText: 'Kategori Tarif Infaq'),
                  items: const [
                    DropdownMenuItem(value: 'REGULER', child: Text('Reguler (Tarif Standar TPQ)')),
                    DropdownMenuItem(value: 'SUBSIDI', child: Text('Subsidi (Nominal Khusus)')),
                    DropdownMenuItem(value: 'BEBAS_INFAQ', child: Text('Bebas Infaq / Yatim')),
                  ],
                  onChanged: (v) => setModalState(() => statusInfaq = v ?? 'REGULER'),
                ),
                if (statusInfaq == 'SUBSIDI') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: khususCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Nominal Subsidi (Rp)'),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: const InputDecoration(labelText: 'PIN Rapor Web 4 Digit (Opsional)'),
                ),
                if (existing == null && statusInfaq != 'BEBAS_INFAQ')
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Tagih Infaq Bulan Berjalan?'),
                    subtitle: const Text('Matikan jika santri masuk akhir bulan (Mulai Bulan Depan)'),
                    value: tagihBulanIni,
                    onChanged: (v) => setModalState(() => tagihBulanIni = v),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (existing != null)
                      TextButton(
                        onPressed: () async {
                          final yes = await showDialog<bool>(
                            context: ctx,
                            builder: (c) => AlertDialog(
                              title: const Text('Nonaktifkan Santri?'),
                              content: Text(
                                '${existing['nama']} tidak akan tampil lagi di daftar santri, absen, dan tagihan baru.',
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(c, true),
                                  child: const Text('Nonaktifkan'),
                                ),
                              ],
                            ),
                          );
                          if (yes != true) return;
                          await widget.repo.deactivateSantri(existing['id'] as int);
                          if (ctx.mounted) Navigator.pop(ctx);
                          await _refresh();
                        },
                        child: const Text('Nonaktifkan', style: TextStyle(color: TPQTokens.brandCoralText)),
                      ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () => _guard.run(() async {
                        final pinRapor = pinCtrl.text.trim();
                        final problem = namaCtrl.text.trim().isEmpty
                            ? 'Nama santri wajib diisi.'
                            : waNumberProblem(waCtrl.text) ??
                                (pinRapor.isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(pinRapor)
                                    ? 'PIN Rapor harus 4 digit angka, atau kosongkan.'
                                    : null);
                        if (problem != null) {
                          await showActionMessage(ctx, problem);
                          return;
                        }
                        final newId = await widget.repo.saveSantri(
                          id: existing?['id'] as int?,
                          nama: namaCtrl.text,
                          namaWali: waliCtrl.text.isEmpty ? 'Wali Santri' : waliCtrl.text,
                          noWaWali: waCtrl.text,
                          levelBacaan: levelCtrl.text,
                          statusInfaq: statusInfaq,
                          nominalInfaqKhusus: int.tryParse(khususCtrl.text),
                          pinRapor: pinCtrl.text,
                        );
                        if (existing == null && tagihBulanIni && statusInfaq != 'BEBAS_INFAQ') {
                          await widget.repo.generateBayarDiMuka(
                            newId,
                            [TpqRepository.currentMonthYm()],
                          );
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                        await _refresh();
                      }),
                      child: const Text('Simpan'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showFormUstadz({Map<String, Object?>? existing}) async {
    final namaCtrl = TextEditingController(text: existing?['nama'] as String? ?? '');
    final waCtrl = TextEditingController(text: existing?['no_wa'] as String? ?? '');
    final specCtrl = TextEditingController(text: existing?['spesialisasi'] as String? ?? '');
    final pinCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Tambah Ustadz / Pengajar' : 'Ubah Data Ustadz'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: namaCtrl, decoration: const InputDecoration(labelText: 'Nama Ustadz *')),
              const SizedBox(height: 10),
              TextField(
                controller: waCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Nomor WA (08... / 628...)'),
              ),
              const SizedBox(height: 10),
              TextField(controller: specCtrl, decoration: const InputDecoration(labelText: 'Spesialisasi')),
              const SizedBox(height: 10),
              TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'PIN Login Ustadz (4-6 digit, Opsional)',
                  helperText: 'Kosongkan jika memakai PIN Kepala saat login',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => _guard.run(() async {
              final pin = pinCtrl.text.trim();
              final problem = namaCtrl.text.trim().isEmpty
                  ? 'Nama Ustadz wajib diisi.'
                  : waNumberProblem(waCtrl.text) ??
                      (pin.isNotEmpty && !RegExp(r'^\d{4,6}$').hasMatch(pin)
                          ? 'PIN Login Ustadz harus 4-6 digit angka, atau kosongkan.'
                          : null);
              if (problem != null) {
                await showActionMessage(ctx, problem);
                return;
              }
              final uid = await widget.repo.saveUstadz(
                id: existing?['id'] as int?,
                nama: namaCtrl.text,
                noWa: waCtrl.text,
                spesialisasi: specCtrl.text,
              );
              if (pin.isNotEmpty) {
                final uList = await widget.repo.listUstadz(activeOnly: false);
                final saved = uList.where((u) => u['id'] == uid).firstOrNull;
                if (saved != null) {
                  await AuthService.setUstadzPin(saved['uuid'] as String, pin);
                }
              }
              if (ctx.mounted) Navigator.pop(ctx);
              await _refresh();
            }),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  // ==================== A3 TAGIHAN INFAQ & CEK TRANSFER ====================
  Widget _buildA3Infaq() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: _infaqQuery,
                      decoration: const InputDecoration(
                        hintText: 'Cari 3 digit kode unik / nama...',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (v) async {
                        _infaqQuery = v;
                        final list = await widget.repo.listTagihan(
                          onlyUnpaid: _onlyUnpaid,
                          queryDigit: _infaqQuery,
                        );
                        if (mounted) setState(() => _tagihanList = list);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Tunggakan'),
                    selected: _onlyUnpaid,
                    onSelected: (v) async {
                      _onlyUnpaid = v;
                      await _refresh();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () async {
                        final count = await widget.repo.generateTagihanBulanan(
                          TpqRepository.currentMonthYm(),
                        );
                        await _refresh();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('$count tagihan baru dibuat')),
                        );
                      },
                      icon: const Icon(Icons.add_card),
                      label: const Text('Tagih Bulan Ini'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _showD3SmartPasteAndQrisTest,
                      icon: const Icon(Icons.content_paste_search),
                      label: const Text('Smart Paste & Uji QRIS'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _showBayarDiMukaDialog,
                      icon: const Icon(Icons.fast_forward),
                      label: const Text('Bayar Di Muka'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _tagihanList.isEmpty
              ? SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: EmptyStateCard(
                    icon: Icons.receipt_long_outlined,
                    title: 'Belum Ada Tagihan Infaq',
                    message: 'Tekan "Tagih Bulan Ini" untuk membuat tagihan aktif dengan kode unik otomatis.',
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _tagihanList.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final t = _tagihanList[idx];
                    final status = t['status_pembayaran'] as String;
                    final isLunas = status == 'LUNAS';
                    final grupKode = t['grup_bayar_kode'] as int?;
                    final nominalUnik = t['nominal_qris_unik'] as int;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${t['nama_santri']} (${t['periode_bulan']})',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                  ),
                                ),
                                StatusBadge(
                                  text: status,
                                  background: isLunas
                                      ? TPQTokens.surfaceSoftEmerald
                                      : TPQTokens.surfaceSoftGold,
                                  foreground: isLunas
                                      ? TPQTokens.brandGreenText
                                      : TPQTokens.brandAmberText,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              children: [
                                Text(
                                  'Nominal Unik: ${QrisService.formatRupiah(nominalUnik)}',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                if (grupKode != null)
                                  Text(
                                    '• Gabungan Keluarga (#$grupKode)',
                                    style: const TextStyle(color: TPQTokens.brandInfoBlue, fontSize: 12),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (!isLunas) ...[
                                  ElevatedButton.icon(
                                    onPressed: () async {
                                      await widget.repo.markTagihanLunas(t['id'] as int);
                                      await _refresh();
                                    },
                                    icon: const Icon(Icons.check_circle_outline, size: 18),
                                    label: const Text('LUNAS'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => _sendWaInfaqReminder(t),
                                    icon: const Icon(Icons.chat_outlined, size: 18),
                                    label: const Text('WA Tagih'),
                                  ),
                                ] else
                                  TextButton.icon(
                                    onPressed: () async {
                                      await widget.repo.cancelTagihanLunas(t['id'] as int);
                                      await _refresh();
                                    },
                                    icon: const Icon(Icons.undo, color: TPQTokens.brandCoralText),
                                    label: const Text(
                                      'Batalkan LUNAS',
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

  Future<void> _sendWaInfaqReminder(Map<String, Object?> tagihan) async {
    final namaTpq = (_profile?['nama_tpq'] as String?) ?? 'TPQ Digital';
    final msg = WaService.buildInfaqMessage(
      namaTpq: namaTpq,
      namaSantri: tagihan['nama_santri'] as String,
      periodeBulan: tagihan['periode_bulan'] as String,
      nominalUnikFormatted: QrisService.formatRupiah(tagihan['nominal_qris_unik'] as int),
      customTemplate: _profile?['template_wa_infaq'] as String?,
    );
    await widget.repo.markTagihanTerkirim(tagihan['id'] as int);
    final ok = await WaService.openWhatsAppChat(tagihan['no_wa_wali'] as String?, msg);
    if (!ok && mounted) {
      await Clipboard.setData(ClipboardData(text: msg));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nomor WA wali kosong atau WhatsApp tidak dapat dibuka. Pesan disalin.')),
      );
    }
    await _refresh();
  }

  Future<void> _showBayarDiMukaDialog() async {
    if (_santriList.isEmpty) {
      await showActionMessage(context, 'Tambahkan minimal 1 santri terlebih dahulu.');
      return;
    }
    var selectedSantriId = _santriList.first['id'] as int;
    var jumlahBulan = 3;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text('Bayar Di Muka (Multi-Bulan)'),
          content: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                isExpanded: true,
                initialValue: selectedSantriId,
                decoration: const InputDecoration(labelText: 'Pilih Santri'),
                items: _santriList
                    .map((s) => DropdownMenuItem(value: s['id'] as int, child: Text(s['nama'] as String)))
                    .toList(),
                onChanged: (v) => setDState(() => selectedSantriId = v ?? selectedSantriId),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                isExpanded: true,
                initialValue: jumlahBulan,
                decoration: const InputDecoration(labelText: 'Jumlah Bulan Ke Depan'),
                items: const [
                  DropdownMenuItem(value: 2, child: Text('2 Bulan')),
                  DropdownMenuItem(value: 3, child: Text('3 Bulan')),
                  DropdownMenuItem(value: 6, child: Text('6 Bulan')),
                ],
                onChanged: (v) => setDState(() => jumlahBulan = v ?? 3),
              ),
            ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                final now = DateTime.now();
                final months = List.generate(jumlahBulan, (i) {
                  final dt = DateTime(now.year, now.month + i, 1);
                  return TpqRepository.currentMonthYm(dt);
                });
                final count = await widget.repo.generateBayarDiMuka(selectedSantriId, months);
                if (ctx.mounted) Navigator.pop(ctx);
                await _refresh();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$count tagihan di muka berhasil dibuat')),
                  );
                }
              },
              child: const Text('Buat Tagihan'),
            ),
          ],
        ),
      ),
    );
  }

  /// D3 Uji QRIS Rp1.000 & Smart Paste Mutasi
  Future<void> _showD3SmartPasteAndQrisTest() async {
    final pasteCtrl = TextEditingController();
    final staticQris = (_profile?['qris_static_payload'] as String?) ?? '';
    String? testDynamicQris;
    List<SmartPasteMatch> matches = [];

    if (staticQris.isNotEmpty && QrisService.isValidQrisPayload(staticQris)) {
      testDynamicQris = QrisService.convertStaticToDynamicQris(staticQris, 1000);
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Smart Paste Mutasi & Uji QRIS Rp1.000',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: pasteCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Tempel teks mutasi bank / notifikasi QRIS',
                    hintText: 'Contoh: CR QRIS Rp 100.007 atau 99.307...',
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () async {
                    final openBills = await widget.repo.listOpenTagihanCandidates();
                    final found = QrisService.parseBankMutationSmartPaste(
                      pasteCtrl.text,
                      openBills,
                    );
                    setModalState(() => matches = found);
                    if (found.isEmpty && ctx.mounted) {
                      await showActionMessage(
                        ctx,
                        pasteCtrl.text.trim().isEmpty
                            ? 'Tempel teks mutasi bank terlebih dahulu.'
                            : 'Tidak ada tagihan terbuka yang cocok dengan nominal di teks ini.',
                        title: 'Belum Ada yang Cocok',
                      );
                    }
                  },
                  icon: const Icon(Icons.search),
                  label: const Text('Cocokkan Nominal Unik'),
                ),
                if (matches.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ...matches.map((m) => Card(
                        child: ListTile(
                          title: Text('${m.candidate.namaSantri} (${m.candidate.periodeBulan})'),
                          subtitle: Text(
                            'Terdeteksi ${QrisService.formatRupiah(m.detectedAmount)} '
                            '${m.estimatedMdrPercent > 0 ? "(Potongan MDR ~${m.estimatedMdrPercent}%)" : "(Tepat)"}',
                          ),
                          trailing: ElevatedButton(
                            onPressed: () async {
                              await widget.repo.markTagihanLunas(
                                m.candidate.tagihanId,
                                metodeBayar: 'QRIS_UNIK',
                                catatan: 'Smart Paste MDR ${m.estimatedMdrPercent}%',
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                              await _refresh();
                            },
                            child: const Text('LUNAS'),
                          ),
                        ),
                      )),
                ],
                const Divider(height: 24),
                const Text('Uji Pindai Mandiri QRIS Rp1.000', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                if (testDynamicQris != null) ...[
                  Center(child: QrImageView(data: testDynamicQris, size: 150)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await widget.repo.upsertProfile(
                          namaTpq: (_profile?['nama_tpq'] as String?) ?? 'TPQ Digital',
                          namaKepalaTpq: _profile?['nama_kepala_tpq'] as String?,
                          ttdImagePath: _profile?['ttd_image_path'] as String?,
                          alamat: _profile?['alamat'] as String?,
                          metodeBacaanDefault:
                              (_profile?['metode_bacaan_default'] as String?) ?? 'IQRO',
                          nominalInfaqDefault:
                              (_profile?['nominal_infaq_default'] as int?) ?? 0,
                          qrisMode: 'DINAMIS_UNIK',
                          qrisStaticPayload: staticQris,
                          qrisImagePath: _profile?['qris_image_path'] as String?,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        await _refresh();
                      },
                      icon: const Icon(Icons.verified),
                      label: const Text('Saya Berhasil Pindai Rp1.000 — Aktifkan QRIS Dinamis'),
                    ),
                  ),
                ] else
                  const Text(
                    'Uji pindai belum tersedia karena kode QRIS belum diisi di tab Cadangan > Pengaturan QRIS. Gambar QRIS biasa tetap bisa dipakai.',
                    style: TextStyle(fontSize: 12, color: TPQTokens.textMuted),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==================== A4 BUKU KAS & KUNCI ====================
  Widget _buildA4Kas() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Saldo Kas TPQ',
                value: QrisService.formatRupiah(_kasSummary.saldo),
                icon: Icons.account_balance_wallet,
                bgColor: TPQTokens.surfaceSoftEmerald,
                accentColor: TPQTokens.brandGreenText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Total Masuk',
                value: QrisService.formatRupiah(_kasSummary.totalMasuk),
                icon: Icons.arrow_downward,
                accentColor: TPQTokens.brandGreenText,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KpiCard(
                label: 'Total Keluar',
                value: QrisService.formatRupiah(_kasSummary.totalKeluar),
                icon: Icons.arrow_upward,
                accentColor: TPQTokens.brandCoralText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _showD4CatatKas,
                icon: const Icon(Icons.add),
                label: const Text('Catat Kas Masuk / Keluar'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _configureAppLock,
              icon: const Icon(Icons.security),
              label: const Text('Kunci PIN'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Riwayat Buku Kas', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        if (_kasList.isEmpty)
          const EmptyStateCard(
            icon: Icons.receipt_outlined,
            title: 'Belum Ada Transaksi Kas',
            message: 'Pembayaran Infaq LUNAS atau transaksi manual akan otomatis tercatat di sini.',
          )
        else
          ..._kasList.map((k) {
            final isMasuk = k['jenis'] == 'MASUK';
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        isMasuk ? TPQTokens.surfaceSoftEmerald : TPQTokens.surfaceSoftCoral,
                    child: Icon(
                      isMasuk ? Icons.south_west : Icons.north_east,
                      color: isMasuk ? TPQTokens.brandGreenText : TPQTokens.brandCoralText,
                    ),
                  ),
                  title: Text(k['kategori'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${k['tanggal']} • ${k['keterangan'] ?? '-'}'),
                  trailing: Text(
                    '${isMasuk ? '+' : '-'}${QrisService.formatRupiah(k['nominal'] as int)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: isMasuk ? TPQTokens.brandGreenText : TPQTokens.brandCoralText,
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Future<void> _showD4CatatKas() async {
    var jenis = 'KELUAR';
    final katCtrl = TextEditingController(text: 'Mukafaah Ustadz');
    final nomCtrl = TextEditingController();
    final ketCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text('Catat Transaksi Kas'),
          content: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'MASUK', label: Text('Masuk')),
                  ButtonSegment(value: 'KELUAR', label: Text('Keluar')),
                ],
                selected: {jenis},
                onSelectionChanged: (s) => setDState(() => jenis = s.first),
              ),
              const SizedBox(height: 10),
              TextField(controller: katCtrl, decoration: const InputDecoration(labelText: 'Kategori')),
              const SizedBox(height: 10),
              TextField(
                controller: nomCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Nominal (Rp)'),
              ),
              const SizedBox(height: 10),
              TextField(controller: ketCtrl, decoration: const InputDecoration(labelText: 'Keterangan')),
            ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () => _guard.run(() async {
                final nom = int.tryParse(nomCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                if (nom <= 0) {
                  await showActionMessage(ctx, 'Isi nominal dengan angka lebih dari 0.');
                  return;
                }
                await widget.repo.addKasManual(
                  jenis: jenis,
                  kategori: katCtrl.text,
                  nominal: nom,
                  keterangan: ketCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                await _refresh();
              }),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _configureAppLock() async {
    final pinCtrl = TextEditingController();
    var enabled = ((_profile?['app_lock_enabled'] as int?) ?? 0) == 1;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text('Pengaturan Kunci Keuangan & Backup'),
          content: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Aktifkan Kunci Menu Keuangan'),
                value: enabled,
                onChanged: (v) => setDState(() => enabled = v),
              ),
              if (enabled)
                TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Atur PIN Baru (4-6 digit)'),
                ),
            ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();
                final pin = pinCtrl.text.trim();
                final needsPin = pin.isNotEmpty || prefs.getString('qaluna_app_lock_pin_hash') == null;
                if (enabled && needsPin && !RegExp(r'^\d{4,6}$').hasMatch(pin)) {
                  if (ctx.mounted) await showActionMessage(ctx, 'Atur PIN kunci 4-6 digit angka.');
                  return;
                }
                if (enabled && pin.isNotEmpty) {
                  final hash = sha256.convert(utf8.encode(pin)).toString();
                  await prefs.setString('qaluna_app_lock_pin_hash', hash);
                }
                await widget.repo.upsertProfile(
                  namaTpq: (_profile?['nama_tpq'] as String?) ?? 'TPQ Digital',
                  namaKepalaTpq: _profile?['nama_kepala_tpq'] as String?,
                  ttdImagePath: _profile?['ttd_image_path'] as String?,
                  alamat: _profile?['alamat'] as String?,
                  metodeBacaanDefault: (_profile?['metode_bacaan_default'] as String?) ?? 'IQRO',
                  nominalInfaqDefault: (_profile?['nominal_infaq_default'] as int?) ?? 0,
                  qrisMode: (_profile?['qris_mode'] as String?) ?? 'STATIS',
                  qrisStaticPayload: _profile?['qris_static_payload'] as String?,
                  qrisImagePath: _profile?['qris_image_path'] as String?,
                  appLockEnabled: enabled,
                );
                _financeUnlocked = !enabled;
                if (ctx.mounted) Navigator.pop(ctx);
                await _refresh();
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== A5 JADWAL, LIBUR & CADANGAN ====================
  Widget _buildA5JadwalCadangan() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Sesi Mengaji Hari Ini', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        if (_sesiHariIni.isEmpty)
          EmptyStateCard(
            icon: Icons.calendar_today,
            title: 'Belum Ada Jadwal Hari Ini',
            message: 'Tambahkan template jadwal mingguan agar kelas kosong & hari libur terpantau otomatis.',
            actionLabel: 'Tambah Jadwal',
            onAction: _showAddJadwalDialog,
          )
        else
          ..._sesiHariIni.map((s) {
            final status = s['status_sesi'] as String;
            return Card(
              child: ListTile(
                title: Text('${s['jam_mulai']} - ${s['jam_selesai']} • ${s['nama_kelas']}'),
                subtitle: Text(
                  '${s['ruangan']} • Utama: ${s['nama_ustadz_utama']}'
                  '${s['nama_ustadz_pengganti'] != null ? " • Pengganti: ${s['nama_ustadz_pengganti']}" : ""}',
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (val) async {
                    if (val == 'IZIN') {
                      await _showD5PilihPengganti(s);
                    } else {
                      await widget.repo.setSesiStatus(
                        jadwalId: s['id'] as int,
                        tanggalYmd: TpqRepository.todayYmd(),
                        status: val,
                      );
                      await _refresh();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'HADIR', child: Text('Ustadz Hadir')),
                    PopupMenuItem(value: 'IZIN', child: Text('Ustadz Izin / Tunjuk Pengganti')),
                    PopupMenuItem(value: 'LIBUR', child: Text('Liburkan Kelas Ini')),
                  ],
                  child: StatusBadge(text: status),
                ),
              ),
            );
          }),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _showAddJadwalDialog,
                icon: const Icon(Icons.add),
                label: const Text('Tambah Jadwal'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await widget.repo.markHariLiburGlobal(TpqRepository.todayYmd());
                  await _refresh();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Hari ini ditandai libur untuk semua kelas')),
                  );
                },
                icon: const Icon(Icons.event_busy),
                label: const Text('Libur TPQ Global'),
              ),
            ),
          ],
        ),
        const Divider(height: 28),
        const Text('Cadangan Terenkripsi & Sinkronisasi', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: _showD6BackupRestoreSheet,
          icon: const Icon(Icons.shield_outlined),
          label: const Text('Ekspor / Pulihkan Backup (.tpqbak AES-256)'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _exportTpqRoster,
          icon: const Icon(Icons.group_work_outlined),
          label: const Text('Ekspor Daftar Santri ke HP Pembantu (.tpqroster)'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _showProfileAndRaporWebSettings,
          icon: const Icon(Icons.settings_outlined),
          label: const Text('Pengaturan QRIS, TTD Piagam & Rapor Web'),
        ),
      ],
    );
  }

  Future<void> _showAddJadwalDialog() async {
    if (_ustadzList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan minimal 1 Ustadz terlebih dahulu di tab Santri -> Guru')),
      );
      return;
    }
    var hariKe = DateTime.now().weekday;
    var ustadzId = _ustadzList.first['id'] as int;
    final jamMulaiCtrl = TextEditingController(text: '16:00');
    final jamSelesaiCtrl = TextEditingController(text: '17:15');
    final kelasCtrl = TextEditingController(text: 'Iqro & Tahfidz Sore');
    final ruangCtrl = TextEditingController(text: 'Teras Masjid');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text('Tambah Jadwal Mingguan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: hariKe,
                  decoration: const InputDecoration(labelText: 'Hari'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Senin')),
                    DropdownMenuItem(value: 2, child: Text('Selasa')),
                    DropdownMenuItem(value: 3, child: Text('Rabu')),
                    DropdownMenuItem(value: 4, child: Text('Kamis')),
                    DropdownMenuItem(value: 5, child: Text('Jumat')),
                    DropdownMenuItem(value: 6, child: Text('Sabtu')),
                    DropdownMenuItem(value: 7, child: Text('Ahad')),
                  ],
                  onChanged: (v) => setDState(() => hariKe = v ?? hariKe),
                ),
                const SizedBox(height: 8),
                TextField(controller: kelasCtrl, decoration: const InputDecoration(labelText: 'Nama Kelas')),
                const SizedBox(height: 8),
                TextField(controller: ruangCtrl, decoration: const InputDecoration(labelText: 'Ruangan')),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: TextField(controller: jamMulaiCtrl, decoration: const InputDecoration(labelText: 'Mulai'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: jamSelesaiCtrl, decoration: const InputDecoration(labelText: 'Selesai'))),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: ustadzId,
                  decoration: const InputDecoration(labelText: 'Ustadz Utama'),
                  items: _ustadzList
                      .map((u) => DropdownMenuItem(value: u['id'] as int, child: Text(u['nama'] as String)))
                      .toList(),
                  onChanged: (v) => setDState(() => ustadzId = v ?? ustadzId),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () => _guard.run(() async {
                final jam = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');
                final problem = kelasCtrl.text.trim().isEmpty
                    ? 'Nama kelas wajib diisi.'
                    : !jam.hasMatch(jamMulaiCtrl.text.trim()) || !jam.hasMatch(jamSelesaiCtrl.text.trim())
                        ? 'Tulis jam dengan format 16:00.'
                        : null;
                if (problem != null) {
                  await showActionMessage(ctx, problem);
                  return;
                }
                await widget.repo.saveJadwal(
                  hariKe: hariKe,
                  jamMulai: jamMulaiCtrl.text.trim(),
                  jamSelesai: jamSelesaiCtrl.text.trim(),
                  namaKelas: kelasCtrl.text,
                  ruangan: ruangCtrl.text,
                  ustadzUtamaId: ustadzId,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                await _refresh();
              }),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  /// D5 Pilih Pengganti & Pesan WA
  Future<void> _showD5PilihPengganti(Map<String, Object?> kelasRow) async {
    int? penggantiId = _ustadzList.isNotEmpty ? _ustadzList.first['id'] as int : null;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text('Pilih Ustadz Pengganti'),
          content: DropdownButtonFormField<int?>(
            isExpanded: true,
            initialValue: penggantiId,
            decoration: const InputDecoration(labelText: 'Ustadz Pengganti'),
            items: _ustadzList
                .map((u) => DropdownMenuItem(value: u['id'] as int?, child: Text(u['nama'] as String)))
                .toList(),
            onChanged: (v) => setDState(() => penggantiId = v),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                final jadwalId = (kelasRow['jadwal_id'] ?? kelasRow['id']) as int;
                await widget.repo.setSesiStatus(
                  jadwalId: jadwalId,
                  tanggalYmd: TpqRepository.todayYmd(),
                  status: 'IZIN',
                  ustadzPenggantiId: penggantiId,
                  catatan: 'Ustadz utama izin',
                );
                var terkirim = true;
                if (penggantiId != null) {
                  final u = _ustadzList.firstWhere((e) => e['id'] == penggantiId);
                  terkirim = await WaService.openWhatsAppChat(
                    u['no_wa'] as String?,
                    "Assalamu'alaikum ${u['nama']}, mohon bantuan menggantikan kelas ${kelasRow['nama_kelas']} pukul ${kelasRow['jam_mulai']} hari ini.",
                  );
                }
                if (ctx.mounted) Navigator.pop(ctx);
                await _refresh();
                if (!terkirim && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pengganti tersimpan. Nomor WA Ustadz belum diisi, kabari secara manual.'),
                    ),
                  );
                }
              },
              child: const Text('Simpan & Kabari WA'),
            ),
          ],
        ),
      ),
    );
  }

  /// D6 Backup/Restore AES-256-GCM
  Future<void> _showD6BackupRestoreSheet() async {
    final passCtrl = TextEditingController();

    Future<({String name, String content})?> buildBackup(BuildContext ctx) async {
      final pass = passCtrl.text.trim();
      if (pass.length < 6) {
        await showActionMessage(ctx, 'Isi sandi cadangan minimal 6 karakter.');
        return null;
      }
      final content = await BackupSyncService.exportEncryptedTpqBak(widget.repo.db, passphrase: pass);
      return (name: 'cadangan_${TpqRepository.todayYmd()}.tpqbak', content: content);
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setMState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cadangan Terenkripsi AES-256 (.tpqbak)',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Data dienkripsi di HP ini dengan sandi Anda. Catat sandinya di tempat aman, karena cadangan tidak dapat dibuka tanpa sandi itu.',
                  style: TextStyle(fontSize: 12, color: TPQTokens.textMuted),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Sandi / Passphrase (min. 6 karakter)'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _guard.run(() async {
                          final bak = await buildBackup(ctx);
                          if (bak == null) return;
                          final saved = await FilePicker.saveFile(
                            fileName: bak.name,
                            bytes: utf8.encode(bak.content),
                          );
                          if (saved != null && ctx.mounted) {
                            await showActionMessage(
                              ctx,
                              '${bak.name} tersimpan di HP. Salin juga ke tempat lain agar aman jika HP hilang.',
                              title: 'Cadangan Tersimpan',
                            );
                          }
                        }),
                        icon: const Icon(Icons.save_alt),
                        label: const Text('Simpan ke HP'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _guard.run(() async {
                          final bak = await buildBackup(ctx);
                          if (bak == null) return;
                          final dir = await getTemporaryDirectory();
                          final file = File(p.join(dir.path, bak.name));
                          await file.writeAsString(bak.content);
                          await SharePlus.instance.share(
                            ShareParams(
                              files: [XFile(file.path)],
                              text: 'Cadangan Terenkripsi QALUNA',
                            ),
                          );
                        }),
                        icon: const Icon(Icons.share),
                        label: const Text('Bagikan'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          if (passCtrl.text.trim().length < 6) {
                            await showActionMessage(ctx, 'Isi sandi cadangan minimal 6 karakter.');
                            return;
                          }
                          final picked = await FilePicker.pickFiles();
                          if (picked.isEmpty) return;
                          final pf = picked.first;
                          if (pf.path == null) return;
                          final int count;
                          try {
                            final bytes = await File(pf.path!).readAsBytes();
                            count = await BackupSyncService.restoreEncryptedTpqBak(
                              widget.repo.db,
                              bakJsonContent: utf8.decode(bytes),
                              passphrase: passCtrl.text.trim(),
                            );
                          } catch (_) {
                            if (ctx.mounted) {
                              await showActionMessage(
                                ctx,
                                'Cadangan gagal dipulihkan. Pastikan file .tpqbak dan sandinya benar.',
                              );
                            }
                            return;
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                          await _refresh();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Berhasil memulihkan $count baris data')),
                            );
                          }
                        },
                        icon: const Icon(Icons.restore),
                        label: const Text('Pulihkan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _shareInvite() async {
    final kode = (_profile?['kode_tpq'] as String?) ?? '-';
    final nama = (_profile?['nama_tpq'] as String?) ?? 'TPQ';
    final msg = "Assalamu'alaikum. Silakan gunakan aplikasi QALUNA untuk $nama.\n\n"
        '1. Pasang QALUNA dari Play Store.\n'
        '2. Tekan "Gabung ke TPQ" lalu masuk dengan akun Google.\n'
        '3. Pilih peran (Wali Santri / Ustadz), isi Kode Lembaga: *$kode*\n'
        '4. Isi nomor WhatsApp Anda yang terdaftar di TPQ.\n\n'
        'Rapor, setoran & tagihan anak akan muncul otomatis.';
    await SharePlus.instance.share(ShareParams(text: msg));
    if (!CloudSyncService.isLoggedIn && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Catatan: HP Kepala belum terhubung cloud. Keluar lalu tekan "Masuk dengan Akun Google" agar Ustadz & Wali bisa bergabung.'),
        ),
      );
    }
  }

  Future<void> _syncCloudNow() async {
    if (!CloudSyncService.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum masuk Google. Keluar lalu tekan "Masuk dengan Akun Google".')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Menyinkronkan data cloud...')),
    );
    try {
      await CloudSyncService.syncLocalToCloud(widget.repo);
      final pulled = await CloudSyncService.pullFromCloud(widget.repo);
      if (!mounted) return;
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sinkron selesai. $pulled setoran baru dari HP lain.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sinkron gagal: ${e.toString().split('\n').first}')),
      );
    }
  }

  Future<void> _exportTpqRoster() async {
    final jsonStr = await BackupSyncService.exportTpqRoster(widget.repo.db);
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'qaluna_roster_${TpqRepository.todayYmd()}.tpqroster'));
    await file.writeAsString(jsonStr);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Daftar Santri QALUNA (.tpqroster)',
      ),
    );
  }

  Future<void> _showProfileAndRaporWebSettings() async {
    final qrisPayloadCtrl = TextEditingController(text: _profile?['qris_static_payload'] as String? ?? '');
    final gasUrlCtrl = TextEditingController(text: _profile?['rapor_apps_script_url'] as String? ?? '');
    String? ttdPath = _profile?['ttd_image_path'] as String?;
    String? qrisImgPath = _profile?['qris_image_path'] as String?;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text('Pengaturan QRIS Statis, TTD & Rapor'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Unggah Gambar QRIS Statis (Bebas Bank / E-Wallet Manapun)',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                if (qrisImgPath != null && File(qrisImgPath!).existsSync())
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        File(qrisImgPath!),
                        height: 130,
                        width: double.infinity,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final files = await FilePicker.pickFiles(type: FileType.image);
                      if (files.isNotEmpty && files.first.path != null) {
                        final appDir = await getApplicationDocumentsDirectory();
                        final dest = File(p.join(appDir.path, 'qris_statis_tpq_${DateTime.now().millisecondsSinceEpoch}.png'));
                        await File(files.first.path!).copy(dest.path);
                        setDState(() => qrisImgPath = dest.path);
                      }
                    },
                    icon: const Icon(Icons.qr_code_scanner),
                    label: Text(qrisImgPath != null ? 'Ganti Gambar QRIS Statis' : 'Upload Gambar QRIS Statis'),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: qrisPayloadCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Isi Kode QRIS (Opsional)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: gasUrlCtrl,
                  decoration: const InputDecoration(labelText: 'URL Web App Google Apps Script (Opsional)'),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final files = await FilePicker.pickFiles(type: FileType.image);
                      if (files.isNotEmpty && files.first.path != null) {
                        final appDir = await getApplicationDocumentsDirectory();
                        final dest = File(p.join(appDir.path, 'ttd_kepala_tpq_${DateTime.now().millisecondsSinceEpoch}.png'));
                        await File(files.first.path!).copy(dest.path);
                        setDState(() => ttdPath = dest.path);
                      }
                    },
                    icon: const Icon(Icons.draw_outlined),
                    label: Text(ttdPath != null ? 'TTD Terpilih' : 'Unggah PNG TTD Kepala TPQ'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                await widget.repo.upsertProfile(
                  namaTpq: (_profile?['nama_tpq'] as String?) ?? 'TPQ Digital',
                  namaKepalaTpq: _profile?['nama_kepala_tpq'] as String?,
                  ttdImagePath: ttdPath,
                  alamat: _profile?['alamat'] as String?,
                  metodeBacaanDefault: (_profile?['metode_bacaan_default'] as String?) ?? 'IQRO',
                  nominalInfaqDefault: (_profile?['nominal_infaq_default'] as int?) ?? 0,
                  qrisMode: (_profile?['qris_mode'] as String?) ?? 'STATIS',
                  qrisStaticPayload: qrisPayloadCtrl.text,
                  qrisImagePath: qrisImgPath,
                  raporAppsScriptUrl: gasUrlCtrl.text,
                  appLockEnabled: ((_profile?['app_lock_enabled'] as int?) ?? 0) == 1,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                await _refresh();
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
