import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/auth_service.dart';
import '../../services/backup_sync_service.dart';
import '../../services/cloud_sync_service.dart';
import '../../services/tpq_repository.dart';
import '../../theme/tpq_tokens.dart';
import '../widgets/qaluna_icons.dart';
import '../widgets/qaluna_widgets.dart';
import 'setup_wizard_screen.dart';

enum QalunaRole { kepala, ustadz, wali, mentor }

class LoginSession {
  final QalunaRole role;
  final String? tpqKode;
  final int? ustadzId;
  final String? ustadzNama;
  final int? waliSantriId;
  final String? mentorNama;
  final String? googleEmail;

  const LoginSession({
    required this.role,
    this.tpqKode,
    this.ustadzId,
    this.ustadzNama,
    this.waliSantriId,
    this.mentorNama,
    this.googleEmail,
  });

  Map<String, dynamic> toJson() => {
        'role': role.name,
        'tpqKode': tpqKode,
        'ustadzId': ustadzId,
        'ustadzNama': ustadzNama,
        'waliSantriId': waliSantriId,
        'mentorNama': mentorNama,
        'googleEmail': googleEmail,
      };

  factory LoginSession.fromJson(Map<String, dynamic> json) {
    final roleName = json['role'] as String? ?? 'kepala';
    final role = QalunaRole.values.firstWhere(
      (r) => r.name == roleName,
      orElse: () => QalunaRole.kepala,
    );
    return LoginSession(
      role: role,
      tpqKode: json['tpqKode'] as String?,
      ustadzId: json['ustadzId'] as int?,
      ustadzNama: json['ustadzNama'] as String?,
      waliSantriId: json['waliSantriId'] as int?,
      mentorNama: json['mentorNama'] as String?,
      googleEmail: json['googleEmail'] as String?,
    );
  }
}

/// Welcome Gateway + Google Sign-In + Separate Role Login Screens + Persistent Session.
class LoginScreen extends StatefulWidget {
  final TpqRepository repo;
  final bool needsSetup;
  final void Function(LoginSession session) onLoggedIn;
  final VoidCallback onProfileChanged;

  const LoginScreen({
    super.key,
    required this.repo,
    required this.needsSetup,
    required this.onLoggedIn,
    required this.onProfileChanged,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  QalunaRole? _chosenPortal;
  bool _loading = true;
  bool _submitting = false;
  String? _errorMsg;
  String? _googleEmailConnected;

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

  Future<void> _completeLogin(LoginSession session) async {
    await AuthService.saveSessionJson(session.toJson());
    if (mounted) widget.onLoggedIn(session);
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _errorMsg = null;
      _submitting = true;
    });
    try {
      final webClientId = CloudSyncService.googleWebClientId;
      final googleSignIn = GoogleSignIn(
        scopes: const ['email', 'profile'],
        serverClientId: webClientId.isEmpty ? null : webClientId,
      );
      final account = await googleSignIn.signIn();
      if (account == null) return;

      if (CloudSyncService.isConfigured && webClientId.isNotEmpty) {
        try {
          final auth = await account.authentication;
          if (auth.idToken != null) {
            final res = await CloudSyncService.client!.auth.signInWithIdToken(
              provider: OAuthProvider.google,
              idToken: auth.idToken!,
              accessToken: auth.accessToken,
            );
            final user = res.user;
            if (user != null) {
              final memberships = await CloudSyncService.fetchMembershipsForCurrentUser();
              if (memberships.length == 1) {
                final m = memberships.first;
                if (_profile == null) {
                  await widget.repo.upsertProfile(
                    kodeTpq: m.kodeTpq,
                    namaTpq: m.namaTpq,
                  );
                }
                final role = QalunaRole.values.firstWhere(
                  (r) => r.name == m.role,
                  orElse: () => QalunaRole.wali,
                );
                await _completeLogin(LoginSession(
                  role: role,
                  tpqKode: m.kodeTpq,
                  googleEmail: user.email,
                ));
                return;
              }
              if (mounted) {
                setState(() {
                  _googleEmailConnected = user.email;
                  _errorMsg = memberships.isEmpty
                      ? 'Akun ${user.email} terhubung. Silakan daftarkan TPQ baru atau pilih portal peran di bawah.'
                      : 'Akun ${user.email} terdaftar di beberapa peran. Pilih portal di bawah.';
                });
              }
              return;
            }
          }
        } catch (cloudErr) {
          if (mounted) {
            setState(() {
              _googleEmailConnected = account.email;
              _errorMsg =
                  'Akun Google ${account.email} terhubung di perangkat (OAuth Supabase belum aktif: ${cloudErr.toString().split('\n').first}). Gunakan tombol Email Cloud atau Portal Peran di bawah.';
            });
          }
          return;
        }
      }

      if (mounted) {
        setState(() {
          _googleEmailConnected = account.email;
          _errorMsg = CloudSyncService.isLoggedIn
              ? 'Akun Google ${account.email} terhubung & Cloud Supabase aktif. Silakan daftarkan TPQ baru atau pilih portal peran di bawah.'
              : 'Akun Google ${account.email} terhubung di perangkat. Untuk sync Cloud langsung tanpa sandi, aktifkan Google Provider di Supabase & isi GOOGLE_WEB_CLIENT_ID di .env.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMsg =
            'Login Google gagal di perangkat (${e.toString().split('\n').first}). Silakan gunakan Masuk / Daftar Email Cloud atau Portal Peran di bawah.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _showCloudEmailAuthDialog() async {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    bool isRegister = false;
    String? dialogErr;
    bool busy = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: Text(isRegister ? 'Daftar Akun Cloud QALUNA' : 'Masuk Akun Cloud QALUNA'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dialogErr != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FriendlyErrorBanner(title: 'Info Cloud', message: dialogErr!),
                  ),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email Lembaga / Pengurus'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Kata Sandi (min. 6 karakter)'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: busy ? null : () => setDState(() => isRegister = !isRegister),
                  child: Text(isRegister
                      ? 'Sudah punya akun? Masuk di sini'
                      : 'Belum punya akun cloud? Daftar baru'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: busy
                  ? null
                  : () async {
                      final email = emailCtrl.text.trim();
                      final pass = passCtrl.text;
                      if (email.isEmpty || pass.length < 6) {
                        setDState(() => dialogErr = 'Isi email valid dan sandi minimal 6 karakter.');
                        return;
                      }
                      setDState(() {
                        busy = true;
                        dialogErr = null;
                      });
                      try {
                        if (isRegister) {
                          final res = await CloudSyncService.signUpWithEmail(
                            email: email,
                            password: pass,
                          );
                          if (res.session == null) {
                            setDState(() {
                              busy = false;
                              dialogErr =
                                  'Pendaftaran berhasil! Cek inbox $email untuk verifikasi, lalu masuk kembali.';
                            });
                            return;
                          }
                        } else {
                          await CloudSyncService.signInWithEmail(
                            email: email,
                            password: pass,
                          );
                        }
                        final memberships = await CloudSyncService.fetchMembershipsForCurrentUser();
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (!mounted) return;
                        if (memberships.length == 1) {
                          final m = memberships.first;
                          if (_profile == null) {
                            await widget.repo.upsertProfile(
                              kodeTpq: m.kodeTpq,
                              namaTpq: m.namaTpq,
                            );
                          }
                          final role = QalunaRole.values.firstWhere(
                            (r) => r.name == m.role,
                            orElse: () => QalunaRole.kepala,
                          );
                          await _completeLogin(LoginSession(
                            role: role,
                            tpqKode: m.kodeTpq,
                            googleEmail: email,
                          ));
                          return;
                        }
                        setState(() {
                          _googleEmailConnected = email;
                          _errorMsg = memberships.isEmpty
                              ? 'Cloud Supabase terhubung ($email). Silakan tekan "Daftarkan TPQ Baru" di bawah.'
                              : 'Cloud terhubung ($email). Pilih portal di bawah.';
                        });
                      } catch (e) {
                        setDState(() {
                          busy = false;
                          dialogErr = e.toString().replaceFirst('AuthException(', '').replaceAll(')', '');
                        });
                      }
                    },
              child: Text(busy ? 'Memproses...' : (isRegister ? 'Daftar' : 'Masuk')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSetupWizard() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SetupWizardScreen(
          repo: widget.repo,
          onCompleted: (session) async {
            Navigator.of(context).pop();
            await AuthService.saveSessionJson(session.toJson());
            widget.onLoggedIn(session);
          },
          onRestoredNeedLogin: () async {
            Navigator.of(context).pop();
            widget.onProfileChanged();
            await _loadData();
          },
        ),
      ),
    );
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
      widget.onProfileChanged();
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data TPQ berhasil dipulihkan! Silakan masuk sesuai peran.')),
        );
      }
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
      await _completeLogin(LoginSession(
        role: QalunaRole.mentor,
        mentorNama: 'Kakak Pembantu',
        googleEmail: _googleEmailConnected,
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengimpor .tpqroster: $e')),
        );
      }
    }
  }

  Future<void> _loginKepala({bool useBiometric = false}) async {
    setState(() {
      _errorMsg = null;
      _submitting = true;
    });
    try {
      final kode = _profile?['kode_tpq'] as String?;
      if (!_hasKepalaPin) {
        final newPin = _newPinCtrl.text.trim();
        if (newPin.length < 4 || newPin.length > 6) {
          setState(() => _errorMsg = 'Buat PIN Kepala baru (4-6 digit angka) terlebih dahulu.');
          return;
        }
        await AuthService.setKepalaPin(newPin);
        await _completeLogin(LoginSession(
          role: QalunaRole.kepala,
          tpqKode: kode,
          googleEmail: _googleEmailConnected,
        ));
        return;
      }

      if (useBiometric) {
        final ok = await AuthService.authenticateWithBiometrics();
        if (ok) {
          await _completeLogin(LoginSession(
            role: QalunaRole.kepala,
            tpqKode: kode,
            googleEmail: _googleEmailConnected,
          ));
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
      await _completeLogin(LoginSession(
        role: QalunaRole.kepala,
        tpqKode: kode,
        googleEmail: _googleEmailConnected,
      ));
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
      await _completeLogin(LoginSession(
        role: QalunaRole.ustadz,
        tpqKode: _profile?['kode_tpq'] as String?,
        ustadzId: ustadz['id'] as int,
        ustadzNama: ustadz['nama'] as String,
        googleEmail: _googleEmailConnected,
      ));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _loginWali() async {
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

    await _completeLogin(LoginSession(
      role: QalunaRole.wali,
      tpqKode: _profile?['kode_tpq'] as String?,
      waliSantriId: s['id'] as int,
      googleEmail: _googleEmailConnected,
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
      await _completeLogin(LoginSession(
        role: QalunaRole.mentor,
        tpqKode: _profile?['kode_tpq'] as String?,
        mentorNama: nama,
        googleEmail: _googleEmailConnected,
      ));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasInstitution = _profile != null;
    final namaTpq = (_profile?['nama_tpq'] as String?) ?? 'QALUNA';
    final kodeTpq = (_profile?['kode_tpq'] as String?) ?? 'BELUM TERDAFTAR';

    return Scaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                QalunaHeader(
                  title: hasInstitution ? namaTpq : 'Selamat Datang di QALUNA',
                  subtitle: _chosenPortal == null
                      ? (hasInstitution
                          ? 'Kode Lembaga: $kodeTpq • ${CloudSyncService.isConfigured ? "Cloud Supabase Aktif" : "Mode Lokal"}'
                          : 'Islamic Education Management System • ${CloudSyncService.isConfigured ? "Cloud Aktif" : "Mode Lokal"}')
                      : 'Masuk Portal ${_roleTitle(_chosenPortal!)}',
                  institutionBadge: hasInstitution ? 'QALUNA TPQ' : 'QALUNA',
                  roleLabel: _chosenPortal == null ? 'Login Awal' : 'Ganti Portal',
                  roleIcon: _chosenPortal == null ? Icons.verified_user_outlined : Icons.arrow_back,
                  onSwitchRole: _chosenPortal == null
                      ? null
                      : () => setState(() {
                            _chosenPortal = null;
                            _errorMsg = null;
                            _pinCtrl.clear();
                          }),
                ),
                QalunaOverlapBody(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: _chosenPortal == null
                        ? _buildWelcomeGateway(hasInstitution)
                        : _buildDedicatedRoleLogin(),
                  ),
                ),
              ],
            ),
    );
  }

  String _roleTitle(QalunaRole r) => switch (r) {
        QalunaRole.kepala => 'Kepala / Bendahara TPQ',
        QalunaRole.ustadz => 'Ustadz / Ustadzah',
        QalunaRole.wali => 'Wali Santri / Orang Tua',
        QalunaRole.mentor => 'Santri Senior (Pembantu)',
      };

  Widget _buildWelcomeGateway(bool hasInstitution) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_errorMsg != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: FriendlyErrorBanner(title: 'Info Akun', message: _errorMsg!),
          ),
        // Always visible Google Sign-In button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: TPQTokens.textDark,
              side: const BorderSide(color: TPQTokens.borderCard, width: 1.5),
            ),
            onPressed: _submitting ? null : _handleGoogleSignIn,
            icon: const Icon(Icons.g_mobiledata, size: 30, color: TPQTokens.brandInfoBlue),
            label: Text(
              _googleEmailConnected != null
                  ? 'Google: $_googleEmailConnected'
                  : 'Masuk dengan Akun Google',
            ),
          ),
        ),
        if (CloudSyncService.isConfigured) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _submitting ? null : _showCloudEmailAuthDialog,
              icon: const QalunaVectorIcon(QalunaIconName.icOfflineSync, size: 20),
              label: Text(
                CloudSyncService.isLoggedIn
                    ? 'Cloud Aktif: ${CloudSyncService.client?.auth.currentUser?.email ?? "Terhubung"}'
                    : 'Masuk / Daftar Email Cloud',
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (!hasInstitution) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: TPQTokens.surfaceSoftEmerald,
              borderRadius: BorderRadius.circular(TPQTokens.radiusCard),
              border: Border.all(color: TPQTokens.borderCard),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Baru Pertama Kali Menggunakan QALUNA?',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Daftarkan lembaga TPQ/Tahfidz Anda untuk mendapatkan Kode Lembaga & PIN Kepala, atau pulihkan data yang sudah ada.',
                  style: TextStyle(fontSize: 12.5, color: TPQTokens.textMuted),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _openSetupWizard,
                    icon: const Icon(Icons.add_business_outlined),
                    label: const Text('Daftarkan TPQ Baru'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _restoreFromBak,
                        icon: const QalunaVectorIcon(QalunaIconName.icRecoveryKey, size: 18),
                        label: const Text('Pulihkan Data', maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _setupAsMentorDevice,
                        icon: const QalunaVectorIcon(QalunaIconName.icExcelImport, size: 18),
                        label: const Text('Impor Roster', maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        const Text(
          'Pilih Portal Akun Anda',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Setiap peran memiliki halaman login, sesi tersimpan, dan fitur terpisah.',
          style: TextStyle(fontSize: 12.5, color: TPQTokens.textMuted),
        ),
        const SizedBox(height: 12),
        _portalCard(
          role: QalunaRole.kepala,
          title: 'Kepala / Admin / Bendahara',
          subtitle: 'Beranda lembaga, data santri & guru, infaq, kas, jadwal & cadangan',
          iconName: QalunaIconName.icRoleKepala,
          bg: TPQTokens.surfaceSoftEmerald,
          enabled: hasInstitution,
        ),
        const SizedBox(height: 10),
        _portalCard(
          role: QalunaRole.ustadz,
          title: 'Ustadz / Ustadzah Penyimak',
          subtitle: 'Absen cepat, catat mengaji 1 tangan, periksa pembantu & murajaah',
          iconName: QalunaIconName.icRoleUstadz,
          bg: TPQTokens.surfaceSoftBlue,
          enabled: hasInstitution,
        ),
        const SizedBox(height: 10),
        _portalCard(
          role: QalunaRole.wali,
          title: 'Wali Santri / Orang Tua',
          subtitle: 'Rapor harian, progres per ayat Juz 30/114 surat, piagam & bayar QRIS',
          iconName: QalunaIconName.icRoleWali,
          bg: TPQTokens.surfaceSoftGold,
          enabled: hasInstitution,
        ),
        const SizedBox(height: 10),
        _portalCard(
          role: QalunaRole.mentor,
          title: 'Santri Senior / Mentor Sebaya',
          subtitle: 'Simak bacaan dasar adik kelas & kirim draf tervalidasi ke Ustadz',
          iconName: QalunaIconName.icRoleMentor,
          bg: TPQTokens.surfaceSoftGray,
          enabled: hasInstitution,
        ),
      ],
    );
  }

  Widget _portalCard({
    required QalunaRole role,
    required String title,
    required String subtitle,
    required QalunaIconName iconName,
    required Color bg,
    required bool enabled,
  }) {
    return InkWell(
      onTap: () {
        if (!enabled) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Silakan klik "Daftarkan TPQ Baru" atau pulihkan data terlebih dahulu.'),
            ),
          );
          return;
        }
        setState(() {
          _chosenPortal = role;
          _errorMsg = null;
          _pinCtrl.clear();
        });
      },
      borderRadius: BorderRadius.circular(TPQTokens.radiusCard),
      child: Opacity(
        opacity: enabled ? 1.0 : 0.55,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: TPQTokens.surfaceCard,
            borderRadius: BorderRadius.circular(TPQTokens.radiusCard),
            border: Border.all(color: TPQTokens.borderCard),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(child: QalunaVectorIcon(iconName, size: 26)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 12, color: TPQTokens.textMuted)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16, color: TPQTokens.brandEmeraldDeep),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDedicatedRoleLogin() {
    final role = _chosenPortal!;
    final filteredSantri = _santriSearchCtrl.text.trim().isEmpty
        ? _santriList
        : _santriList
            .where((s) => (s['nama'] as String)
                .toLowerCase()
                .contains(_santriSearchCtrl.text.trim().toLowerCase()))
            .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_errorMsg != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FriendlyErrorBanner(title: 'Gagal Masuk', message: _errorMsg!),
              ),
            if (role == QalunaRole.kepala) ...[
              Text(
                _hasKepalaPin
                    ? 'Login Kepala / Admin TPQ'
                    : 'Buat PIN Kepala TPQ (Pasca-Pemulihan)',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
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
                    onPressed: _submitting ? null : () => _loginKepala(useBiometric: true),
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
            ] else if (role == QalunaRole.ustadz) ...[
              const Text('Login Ustadz / Ustadzah', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              if (_ustadzList.isEmpty)
                const Text('Belum ada Ustadz aktif. Tambahkan dari akun Kepala TPQ.')
              else ...[
                DropdownButtonFormField<int>(
                  initialValue: _selectedUstadzId,
                  decoration: const InputDecoration(labelText: 'Pilih Nama Pengajar'),
                  items: _ustadzList
                      .map((u) => DropdownMenuItem(value: u['id'] as int, child: Text(u['nama'] as String)))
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
            ] else if (role == QalunaRole.wali) ...[
              const Text('Login Portal Wali Santri', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              if (_santriList.isEmpty)
                const Text('Belum ada santri aktif terdaftar.')
              else ...[
                TextField(
                  controller: _santriSearchCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Cari Nama Anak',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (_) => setState(() {
                    if (filteredSantri.isNotEmpty &&
                        !filteredSantri.any((s) => s['id'] == _selectedSantriId)) {
                      _selectedSantriId = filteredSantri.first['id'] as int;
                    }
                  }),
                ),
                const SizedBox(height: 10),
                if (filteredSantri.isNotEmpty)
                  DropdownButtonFormField<int>(
                    initialValue: filteredSantri.any((s) => s['id'] == _selectedSantriId)
                        ? _selectedSantriId
                        : filteredSantri.first['id'] as int,
                    decoration: const InputDecoration(labelText: 'Pilih Nama Anak'),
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
                    label: const Text('Masuk ke Rapor Anak'),
                  ),
                ),
              ],
            ] else ...[
              const Text('Login Santri Senior (Pembantu)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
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
    );
  }
}
