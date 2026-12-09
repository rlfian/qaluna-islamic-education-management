import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/tpq_repository.dart';
import '../../theme/tpq_tokens.dart';

enum QalunaRole { kepala, ustadz, wali, mentor }

class LoginSession {
  final QalunaRole role;
  final int? ustadzId;
  final String? ustadzNama;
  final int? waliSantriId;
  final String? mentorNama;

  const LoginSession({
    required this.role,
    this.ustadzId,
    this.ustadzNama,
    this.waliSantriId,
    this.mentorNama,
  });
}

class LoginScreen extends StatefulWidget {
  final TpqRepository repo;
  final void Function(LoginSession session) onLoggedIn;

  const LoginScreen({
    super.key,
    required this.repo,
    required this.onLoggedIn,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  QalunaRole _selectedRole = QalunaRole.kepala;
  bool _loading = true;
  bool _submitting = false;
  String? _errorMsg;

  Map<String, Object?>? _profile;
  List<Map<String, Object?>> _ustadzList = [];
  List<Map<String, Object?>> _santriList = [];
  bool _hasKepalaPin = false;
  bool _hasMentorCode = false;

  int? _selectedUstadzId;
  int? _selectedSantriId;

  final _pinCtrl = TextEditingController();
  final _newPinCtrl = TextEditingController();
  final _mentorNamaCtrl = TextEditingController();
  final _santriSearchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    _newPinCtrl.dispose();
    _mentorNamaCtrl.dispose();
    _santriSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final profile = await widget.repo.getProfile();
      final ustadz = await widget.repo.listUstadz(activeOnly: true);
      final santri = await widget.repo.listSantri(activeOnly: true);
      final hasKPin = await AuthService.hasKepalaPin();
      final hasMCode = await AuthService.hasMentorAccessCode();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _ustadzList = ustadz;
        _santriList = santri;
        _hasKepalaPin = hasKPin;
        _hasMentorCode = hasMCode;
        _selectedUstadzId = ustadz.isNotEmpty ? ustadz.first['id'] as int : null;
        _selectedSantriId = santri.isNotEmpty ? santri.first['id'] as int : null;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginKepala({bool useBiometric = false}) async {
    setState(() {
      _errorMsg = null;
      _submitting = true;
    });
    try {
      if (!_hasKepalaPin) {
        final newPin = _newPinCtrl.text.trim();
        if (newPin.length < 4 || newPin.length > 6) {
          setState(() => _errorMsg = 'Buat PIN Kepala baru (4-6 digit angka) terlebih dahulu.');
          return;
        }
        await AuthService.setKepalaPin(newPin);
        if (mounted) {
          widget.onLoggedIn(const LoginSession(role: QalunaRole.kepala));
        }
        return;
      }

      if (useBiometric) {
        final ok = await AuthService.authenticateWithBiometrics();
        if (ok && mounted) {
          widget.onLoggedIn(const LoginSession(role: QalunaRole.kepala));
          return;
        }
        setState(() => _errorMsg = 'Autentikasi biometrik dibatalkan atau gagal.');
        return;
      }

      final pin = _pinCtrl.text.trim();
      if (pin.isEmpty) {
        setState(() => _errorMsg = 'Masukkan PIN Kepala TPQ.');
        return;
      }
      final ok = await AuthService.verifyKepalaPin(pin);
      if (!ok) {
        setState(() => _errorMsg = 'PIN Kepala TPQ salah. Silakan periksa kembali.');
        return;
      }
      if (mounted) {
        widget.onLoggedIn(const LoginSession(role: QalunaRole.kepala));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _loginUstadz() async {
    if (_selectedUstadzId == null) {
      setState(() => _errorMsg = 'Belum ada data Ustadz aktif. Tambahkan dari akun Kepala TPQ.');
      return;
    }
    final pin = _pinCtrl.text.trim();
    if (pin.isEmpty) {
      setState(() => _errorMsg = 'Masukkan PIN Ustadz (atau PIN Kepala TPQ jika belum diatur).');
      return;
    }
    setState(() {
      _errorMsg = null;
      _submitting = true;
    });
    try {
      final ustadz = _ustadzList.firstWhere((u) => u['id'] == _selectedUstadzId);
      final uuid = ustadz['uuid'] as String;
      final hasOwnPin = await AuthService.hasUstadzPin(uuid);
      final ok = hasOwnPin
          ? await AuthService.verifyUstadzPin(uuid, pin)
          : await AuthService.verifyKepalaPin(pin);

      if (!ok) {
        setState(() => _errorMsg = 'PIN Ustadz tidak cocok.');
        return;
      }
      if (mounted) {
        widget.onLoggedIn(LoginSession(
          role: QalunaRole.ustadz,
          ustadzId: ustadz['id'] as int,
          ustadzNama: ustadz['nama'] as String,
        ));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _loginWali() {
    if (_selectedSantriId == null) {
      setState(() => _errorMsg = 'Belum ada data santri terdaftar.');
      return;
    }
    final s = _santriList.firstWhere((e) => e['id'] == _selectedSantriId);
    final wa = (s['no_wa_wali'] as String?) ?? '';
    final pinRapor = (s['pin_rapor'] as String?) ?? '';

    if (pinRapor.isEmpty && wa.length < 4) {
      setState(() => _errorMsg =
          'Nomor WA/PIN Rapor untuk ${s['nama']} belum diatur oleh pengurus TPQ.');
      return;
    }

    final input = _pinCtrl.text.trim();
    if (input.length != 4) {
      setState(() => _errorMsg = 'Masukkan 4 angka terakhir nomor WA wali atau PIN Rapor.');
      return;
    }

    final expectedWaLast4 = wa.length >= 4 ? wa.substring(wa.length - 4) : '';
    final matchesPin = pinRapor.isNotEmpty && input == pinRapor;
    final matchesWa = expectedWaLast4.isNotEmpty && input == expectedWaLast4;
    if (!matchesPin && !matchesWa) {
      setState(() => _errorMsg = '4 angka verifikasi wali tidak cocok.');
      return;
    }

    widget.onLoggedIn(LoginSession(
      role: QalunaRole.wali,
      waliSantriId: s['id'] as int,
    ));
  }

  Future<void> _loginMentor() async {
    final nama = _mentorNamaCtrl.text.trim();
    if (nama.isEmpty) {
      setState(() => _errorMsg = 'Masukkan nama Santri Senior / Kakak Pembantu.');
      return;
    }
    setState(() {
      _errorMsg = null;
      _submitting = true;
    });
    try {
      if (_hasMentorCode) {
        final code = _pinCtrl.text.trim();
        final ok = await AuthService.verifyMentorAccessCode(code) ||
            await AuthService.verifyKepalaPin(code);
        if (!ok) {
          setState(() => _errorMsg = 'Kode akses pembantu tidak cocok.');
          return;
        }
      }
      if (mounted) {
        widget.onLoggedIn(LoginSession(role: QalunaRole.mentor, mentorNama: nama));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final namaTpq = (_profile?['nama_tpq'] as String?) ?? 'TPQ Digital';
    final filteredSantri = _santriSearchCtrl.text.trim().isEmpty
        ? _santriList
        : _santriList
            .where((s) => (s['nama'] as String)
                .toLowerCase()
                .contains(_santriSearchCtrl.text.trim().toLowerCase()))
            .toList();

    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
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
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            namaTpq,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Islamic Education Management System • Masuk Sesuai Peran',
                            style: TextStyle(color: TPQTokens.textOnHeaderSub, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Pilih Peran Masuk',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Kepala / Bendahara'),
                          selected: _selectedRole == QalunaRole.kepala,
                          onSelected: (_) => setState(() {
                            _selectedRole = QalunaRole.kepala;
                            _errorMsg = null;
                            _pinCtrl.clear();
                          }),
                        ),
                        ChoiceChip(
                          label: const Text('Ustadz Penyimak'),
                          selected: _selectedRole == QalunaRole.ustadz,
                          onSelected: (_) => setState(() {
                            _selectedRole = QalunaRole.ustadz;
                            _errorMsg = null;
                            _pinCtrl.clear();
                          }),
                        ),
                        ChoiceChip(
                          label: const Text('Wali Santri'),
                          selected: _selectedRole == QalunaRole.wali,
                          onSelected: (_) => setState(() {
                            _selectedRole = QalunaRole.wali;
                            _errorMsg = null;
                            _pinCtrl.clear();
                          }),
                        ),
                        ChoiceChip(
                          label: const Text('Santri Senior'),
                          selected: _selectedRole == QalunaRole.mentor,
                          onSelected: (_) => setState(() {
                            _selectedRole = QalunaRole.mentor;
                            _errorMsg = null;
                            _pinCtrl.clear();
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_errorMsg != null) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: TPQTokens.surfaceSoftCoral,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  _errorMsg!,
                                  style: const TextStyle(
                                    color: TPQTokens.brandCoralText,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                            if (_selectedRole == QalunaRole.kepala) ...[
                              Text(
                                _hasKepalaPin
                                    ? 'Masuk Akun Kepala / Admin TPQ'
                                    : 'Atur PIN Kepala TPQ (Pasca-Pemulihan)',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 10),
                              if (_hasKepalaPin) ...[
                                TextField(
                                  controller: _pinCtrl,
                                  keyboardType: TextInputType.number,
                                  obscureText: true,
                                  maxLength: 6,
                                  decoration: const InputDecoration(
                                    labelText: 'PIN Kepala TPQ (4-6 digit)',
                                    prefixIcon: Icon(Icons.lock_outline),
                                  ),
                                  onSubmitted: (_) => _loginKepala(),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: _submitting ? null : () => _loginKepala(),
                                    icon: const Icon(Icons.login),
                                    label: const Text('Masuk sebagai Kepala TPQ'),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: _submitting
                                        ? null
                                        : () => _loginKepala(useBiometric: true),
                                    icon: const Icon(Icons.fingerprint),
                                    label: const Text('Masuk dengan Sidik Jari / Biometrik'),
                                  ),
                                ),
                              ] else ...[
                                TextField(
                                  controller: _newPinCtrl,
                                  keyboardType: TextInputType.number,
                                  obscureText: true,
                                  maxLength: 6,
                                  decoration: const InputDecoration(
                                    labelText: 'Buat PIN Kepala Baru (4-6 digit)',
                                    prefixIcon: Icon(Icons.lock_reset),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: _submitting ? null : () => _loginKepala(),
                                    child: const Text('Simpan PIN & Masuk'),
                                  ),
                                ),
                              ],
                            ] else if (_selectedRole == QalunaRole.ustadz) ...[
                              const Text(
                                'Masuk Akun Ustadz / Ustadzah',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 10),
                              if (_ustadzList.isEmpty)
                                const Text(
                                  'Belum ada Ustadz aktif. Silakan masuk sebagai Kepala TPQ untuk menambahkan Ustadz.',
                                  style: TextStyle(color: TPQTokens.textMuted),
                                )
                              else ...[
                                DropdownButtonFormField<int>(
                                  initialValue: _selectedUstadzId,
                                  decoration: const InputDecoration(labelText: 'Pilih Nama Ustadz'),
                                  items: _ustadzList
                                      .map((u) => DropdownMenuItem(
                                            value: u['id'] as int,
                                            child: Text(u['nama'] as String),
                                          ))
                                      .toList(),
                                  onChanged: (v) => setState(() => _selectedUstadzId = v),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _pinCtrl,
                                  keyboardType: TextInputType.number,
                                  obscureText: true,
                                  maxLength: 6,
                                  decoration: const InputDecoration(
                                    labelText: 'PIN Ustadz (atau PIN Kepala jika belum diset)',
                                    prefixIcon: Icon(Icons.lock_outline),
                                  ),
                                  onSubmitted: (_) => _loginUstadz(),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: _submitting ? null : _loginUstadz,
                                    icon: const Icon(Icons.login),
                                    label: const Text('Masuk sebagai Ustadz'),
                                  ),
                                ),
                              ],
                            ] else if (_selectedRole == QalunaRole.wali) ...[
                              const Text(
                                'Masuk Portal Wali Santri',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 10),
                              if (_santriList.isEmpty)
                                const Text(
                                  'Belum ada santri aktif terdaftar.',
                                  style: TextStyle(color: TPQTokens.textMuted),
                                )
                              else ...[
                                TextField(
                                  controller: _santriSearchCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Cari Nama Santri',
                                    prefixIcon: Icon(Icons.search),
                                  ),
                                  onChanged: (_) {
                                    setState(() {
                                      if (filteredSantri.isNotEmpty &&
                                          !filteredSantri.any((s) => s['id'] == _selectedSantriId)) {
                                        _selectedSantriId = filteredSantri.first['id'] as int;
                                      }
                                    });
                                  },
                                ),
                                const SizedBox(height: 10),
                                if (filteredSantri.isNotEmpty)
                                  DropdownButtonFormField<int>(
                                    initialValue: filteredSantri.any((s) => s['id'] == _selectedSantriId)
                                        ? _selectedSantriId
                                        : filteredSantri.first['id'] as int,
                                    decoration: const InputDecoration(labelText: 'Pilih Santri'),
                                    items: filteredSantri
                                        .map((s) => DropdownMenuItem(
                                              value: s['id'] as int,
                                              child: Text('${s['nama']} (${s['nama_wali']})'),
                                            ))
                                        .toList(),
                                    onChanged: (v) => setState(() => _selectedSantriId = v),
                                  ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _pinCtrl,
                                  keyboardType: TextInputType.number,
                                  obscureText: true,
                                  maxLength: 4,
                                  decoration: const InputDecoration(
                                    labelText: '4 Angka Terakhir No. WA Wali / PIN Rapor',
                                    prefixIcon: Icon(Icons.verified_user_outlined),
                                  ),
                                  onSubmitted: (_) => _loginWali(),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: _loginWali,
                                    icon: const Icon(Icons.login),
                                    label: const Text('Buka Rapor Anak'),
                                  ),
                                ),
                              ],
                            ] else ...[
                              const Text(
                                'Masuk Akun Santri Senior (Pembantu)',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _mentorNamaCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Nama Kakak Pembantu',
                                  prefixIcon: Icon(Icons.person_outline),
                                ),
                              ),
                              if (_hasMentorCode) ...[
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _pinCtrl,
                                  obscureText: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Kode Akses Pembantu',
                                    prefixIcon: Icon(Icons.key_outlined),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: _submitting ? null : _loginMentor,
                                  icon: const Icon(Icons.login),
                                  label: const Text('Masuk sebagai Pembantu'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
