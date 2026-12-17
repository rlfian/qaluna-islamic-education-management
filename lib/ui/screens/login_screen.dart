import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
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
  bool _isMemberDevice = false;

  int? _selectedUstadzId;
  int? _selectedSantriId;

  final _scrollCtrl = ScrollController();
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
    _scrollCtrl.dispose();
    _pinCtrl.dispose();
    _newPinCtrl.dispose();
    _mentorNamaCtrl.dispose();
    _santriSearchCtrl.dispose();
    super.dispose();
  }

  void _showError(String message) {
    setState(() => _errorMsg = message);
    _revealError();
  }

  /// The banner sits at the top, so scroll there or the button looks dead.
  void _revealError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final profile = await widget.repo.getProfile();
      final ustadz = await widget.repo.listUstadz(activeOnly: true);
      final santri = await widget.repo.listSantri(activeOnly: true);
      final hasKPin = await AuthService.hasKepalaPin();
      final hasMCode = await AuthService.hasMentorAccessCode();
      final memberDevice = await AuthService.isCloudMemberDevice();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _ustadzList = ustadz;
        _santriList = santri;
        _hasKepalaPin = hasKPin;
        _hasMentorCode = hasMCode;
        _isMemberDevice = memberDevice;
        if (CloudSyncService.isLoggedIn) {
          _googleEmailConnected ??= CloudSyncService.client?.auth.currentUser?.email;
        }
        _selectedUstadzId = ustadz.isNotEmpty ? ustadz.first['id'] as int : null;
        _selectedSantriId = santri.isNotEmpty ? santri.first['id'] as int : null;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _completeLogin(LoginSession session) async {
    await AuthService.saveSessionJson(session.toJson());
    if (session.role == QalunaRole.kepala && CloudSyncService.isLoggedIn) {
      CloudSyncService.syncLocalToCloudInBackground(widget.repo);
    }
    if (mounted) widget.onLoggedIn(session);
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _errorMsg = null;
      _submitting = true;
    });
    try {
      if (!CloudSyncService.isConfigured || CloudSyncService.googleWebClientId.isEmpty) {
        _showError('Login Google belum aktif pada build ini. Gunakan Portal Peran di bawah.');
        return;
      }
      if (CloudSyncService.isLoggedIn) {
        await _afterCloudAuth(CloudSyncService.client?.auth.currentUser?.email ?? '');
        return;
      }
      final user = await CloudSyncService.signInWithGoogle();
      if (user == null) return;
      await _afterCloudAuth(user.email ?? '');
    } catch (e) {
      if (mounted) {
        _showError('Login Google gagal (${e.toString().split('\n').first}). Periksa koneksi internet lalu coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  /// After Google / Email cloud auth: find this account's TPQ memberships and
  /// enter the right portal automatically (pulling the TPQ data first).
  Future<void> _afterCloudAuth(String email) async {
    final memberships = await CloudSyncService.fetchMembershipsForCurrentUser();
    if (!mounted) return;
    final localKode = (_profile?['kode_tpq'] as String?)?.toUpperCase();
    final usable = localKode == null
        ? memberships
        : memberships.where((m) => m.kodeTpq.toUpperCase() == localKode).toList();

    if (usable.isEmpty) {
      setState(() {
        _googleEmailConnected = email;
        if (_profile == null) {
          _errorMsg = memberships.isEmpty
              ? 'Akun $email terhubung, tetapi belum terdaftar di TPQ mana pun.\n'
                  '• Ustadz / Wali Santri: tekan "Gabung ke TPQ".\n'
                  '• Kepala TPQ: tekan "Daftarkan TPQ Baru".'
              : 'Akun $email terhubung.';
        } else if (_isMemberDevice) {
          _errorMsg =
              'Akun $email tidak terdaftar di ${_profile?['nama_tpq'] ?? 'TPQ'} pada perangkat ini. Gunakan akun Google yang sama seperti saat bergabung.';
        } else {
          _errorMsg =
              'Akun $email terhubung. Masuk ke Portal Kepala dengan PIN agar data TPQ ini tersimpan ke cloud.';
        }
      });
      _revealError();
      return;
    }

    // One entry per (TPQ, role); a wali with several children is one entry.
    final groups = <String, List<CloudMembership>>{};
    for (final m in usable) {
      groups.putIfAbsent('${m.tpqId}|${m.role}', () => []).add(m);
    }
    var chosen = groups.values.first;
    if (groups.length > 1) {
      final picked = await showDialog<List<CloudMembership>>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('Masuk sebagai'),
          children: groups.values
              .map((g) => SimpleDialogOption(
                    onPressed: () => Navigator.pop(ctx, g),
                    child: ListTile(
                      title: Text(_roleTitle(_roleFromName(g.first.role))),
                      subtitle: Text('${g.first.namaTpq} • ${g.first.kodeTpq}'),
                    ),
                  ))
              .toList(),
        ),
      );
      if (picked == null || !mounted) return;
      chosen = picked;
    }
    await _enterWithMembership(chosen, email);
  }

  QalunaRole _roleFromName(String name) => QalunaRole.values.firstWhere(
        (r) => r.name == name,
        orElse: () => QalunaRole.wali,
      );

  Future<void> _enterWithMembership(List<CloudMembership> group, String email) async {
    final m = group.first;
    final role = _roleFromName(m.role);
    // Without a PIN, anyone holding this phone could create one after logout,
    // so it is set before any TPQ data reaches the device.
    if (role == QalunaRole.kepala && !await AuthService.hasKepalaPin()) {
      if (!mounted) return;
      final pin = await showCreatePinDialog(context, namaTpq: m.namaTpq);
      if (pin == null) {
        await CloudSyncService.signOut();
        if (mounted) {
          setState(() => _googleEmailConnected = null);
          _showError('PIN Kepala wajib dibuat untuk membuka data ${m.namaTpq} di HP ini. Silakan masuk lagi.');
        }
        return;
      }
      await AuthService.setKepalaPin(pin);
      if (!mounted) return;
      setState(() => _hasKepalaPin = true);
    }
    setState(() {
      _submitting = true;
      _errorMsg = null;
    });
    try {
      try {
        await CloudSyncService.pullFromCloud(widget.repo);
      } catch (e) {
        if (await widget.repo.getProfile() == null) {
          if (mounted) {
            _showError('Gagal mengunduh data ${m.namaTpq} (${e.toString().split('\n').first}). Periksa internet lalu coba lagi.');
          }
          return;
        }
      }
      if (role != QalunaRole.kepala) {
        await AuthService.setCloudMemberDevice(true);
      }

      LoginSession? session;
      switch (role) {
        case QalunaRole.kepala:
          session = LoginSession(role: role, tpqKode: m.kodeTpq, googleEmail: email);
        case QalunaRole.ustadz:
          final rows = await widget.repo.db.query('ustadz',
              where: 'uuid = ?', whereArgs: [m.ustadzId], limit: 1);
          if (rows.isNotEmpty) {
            session = LoginSession(
              role: role,
              tpqKode: m.kodeTpq,
              ustadzId: rows.first['id'] as int,
              ustadzNama: rows.first['nama'] as String,
              googleEmail: email,
            );
          }
        case QalunaRole.wali:
          final ids = group.map((g) => g.santriId).whereType<String>().toList();
          if (ids.isNotEmpty) {
            final rows = await widget.repo.db.query(
              'santri',
              where: 'uuid IN (${List.filled(ids.length, '?').join(',')})',
              whereArgs: ids,
              orderBy: 'nama ASC',
            );
            if (rows.isNotEmpty) {
              session = LoginSession(
                role: role,
                tpqKode: m.kodeTpq,
                waliSantriId: rows.first['id'] as int,
                googleEmail: email,
              );
            }
          }
        case QalunaRole.mentor:
          session = LoginSession(
            role: role,
            tpqKode: m.kodeTpq,
            mentorNama: m.displayName,
            googleEmail: email,
          );
      }
      if (session == null) {
        if (mounted) {
          _showError('Data Anda di ${m.namaTpq} belum lengkap di cloud. Minta Kepala TPQ membuka aplikasinya (dengan internet) agar data tersinkron, lalu coba lagi.');
        }
        return;
      }
      widget.onProfileChanged();
      await _completeLogin(session);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  /// Ustadz / Wali: join a TPQ with Kode Lembaga + registered WhatsApp number.
  Future<void> _showJoinTpqDialog() async {
    if (!CloudSyncService.isConfigured) {
      _showError('Fitur cloud belum aktif pada build ini.');
      return;
    }
    if (!CloudSyncService.isLoggedIn) {
      setState(() {
        _errorMsg = null;
        _submitting = true;
      });
      try {
        final user = await CloudSyncService.signInWithGoogle();
        if (user == null || !mounted) return;
        setState(() => _googleEmailConnected = user.email);
        // Already a member? Go straight in.
        final existing = await CloudSyncService.fetchMembershipsForCurrentUser();
        if (existing.isNotEmpty) {
          await _afterCloudAuth(user.email ?? '');
          return;
        }
      } catch (e) {
        if (mounted) {
          _showError('Login Google gagal (${e.toString().split('\n').first}). Periksa koneksi internet lalu coba lagi.');
        }
        return;
      } finally {
        if (mounted) setState(() => _submitting = false);
      }
    }
    if (!mounted) return;

    final kodeCtrl = TextEditingController();
    final waCtrl = TextEditingController();
    var role = 'wali';
    String? dialogErr;
    var busy = false;

    final joined = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Gabung ke TPQ'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (dialogErr != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FriendlyErrorBanner(title: 'Belum Berhasil', message: dialogErr!),
                  ),
                const Text(
                  'Minta Kode Lembaga (contoh: QAL-AB12) kepada Kepala TPQ. Gunakan nomor WhatsApp yang dicatat Kepala TPQ untuk Anda.',
                  style: TextStyle(fontSize: 12.5, color: TPQTokens.textMuted),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'wali', label: Text('Wali Santri'), icon: Icon(Icons.family_restroom)),
                    ButtonSegment(value: 'ustadz', label: Text('Ustadz'), icon: Icon(Icons.school_outlined)),
                  ],
                  selected: {role},
                  onSelectionChanged: busy ? null : (v) => setD(() => role = v.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: kodeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Kode Lembaga',
                    hintText: 'QAL-XXXX',
                    prefixIcon: Icon(Icons.apartment_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: waCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: role == 'wali'
                        ? 'No. WhatsApp Wali (terdaftar di TPQ)'
                        : 'No. WhatsApp Ustadz (terdaftar di TPQ)',
                    hintText: '08xxxxxxxxxx',
                    prefixIcon: const Icon(Icons.phone_android),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (kodeCtrl.text.trim().isEmpty || waCtrl.text.trim().isEmpty) {
                        setD(() => dialogErr = 'Isi Kode Lembaga dan nomor WhatsApp.');
                        return;
                      }
                      setD(() {
                        busy = true;
                        dialogErr = null;
                      });
                      try {
                        final res = await CloudSyncService.joinTpq(
                          kodeTpq: kodeCtrl.text,
                          role: role,
                          noWa: waCtrl.text,
                        );
                        if (res.ok) {
                          if (ctx.mounted) Navigator.pop(ctx, true);
                          return;
                        }
                        setD(() {
                          busy = false;
                          dialogErr = res.message;
                        });
                      } catch (e) {
                        setD(() {
                          busy = false;
                          dialogErr = 'Gagal terhubung ke cloud: ${e.toString().split('\n').first}';
                        });
                      }
                    },
              child: Text(busy ? 'Memeriksa...' : 'Gabung'),
            ),
          ],
        ),
      ),
    );
    if (joined == true && mounted) {
      await _afterCloudAuth(CloudSyncService.client?.auth.currentUser?.email ?? '');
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
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (!mounted) return;
                        await _afterCloudAuth(email);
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
    final String raw;
    try {
      raw = utf8.decode(await File(files.first.path!).readAsBytes());
    } catch (_) {
      if (mounted) await showActionMessage(context, 'File ini bukan cadangan .tpqbak yang valid.');
      return;
    }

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
          _showError('Buat PIN Kepala baru (4-6 digit angka) terlebih dahulu.');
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
        _showError('Sidik jari tidak terverifikasi atau belum aktif di HP ini. Masuk dengan PIN Kepala TPQ.');
        return;
      }

      final pin = _pinCtrl.text.trim();
      if (pin.isEmpty) {
        _showError('Masukkan PIN Kepala TPQ.');
        return;
      }
      final ok = await AuthService.verifyKepalaPin(pin);
      if (!ok) {
        _showError('PIN Kepala TPQ salah. Silakan periksa kembali.');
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
      _showError('Belum ada data Ustadz aktif. Tambahkan dari akun Kepala TPQ.');
      return;
    }
    final pin = _pinCtrl.text.trim();
    if (pin.isEmpty) {
      _showError('Masukkan PIN Ustadz (atau PIN Kepala TPQ jika belum diatur).');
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
        _showError('PIN Ustadz tidak cocok.');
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
      _showError('Belum ada data santri terdaftar.');
      return;
    }
    final s = _santriList.firstWhere((e) => e['id'] == _selectedSantriId);
    final wa = (s['no_wa_wali'] as String?) ?? '';
    final pinRapor = (s['pin_rapor'] as String?) ?? '';
    if (pinRapor.isEmpty && wa.length < 4) {
      _showError('Nomor WA/PIN Rapor untuk ${s['nama']} belum diatur oleh pengurus TPQ.');
      return;
    }

    final input = _pinCtrl.text.trim();
    if (input.length != 4) {
      _showError('Masukkan 4 angka terakhir nomor WA wali atau PIN Rapor.');
      return;
    }

    final expectedWaLast4 = wa.length >= 4 ? wa.substring(wa.length - 4) : '';
    final matchesPin = pinRapor.isNotEmpty && input == pinRapor;
    final matchesWa = expectedWaLast4.isNotEmpty && input == expectedWaLast4;
    if (!matchesPin && !matchesWa) {
      _showError('4 angka verifikasi wali tidak cocok.');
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
      _showError('Masukkan nama Santri Senior / Kakak Pembantu.');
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
          _showError('Kode akses pembantu tidak cocok.');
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

    return PopScope(
      canPop: _chosenPortal == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closePortal();
      },
      child: Scaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                QalunaHeader(
                  title: hasInstitution ? namaTpq : 'Selamat Datang di QALUNA',
                  subtitle: _chosenPortal == null
                      ? (hasInstitution
                          ? 'Kode Lembaga: $kodeTpq • ${CloudSyncService.isConfigured ? "Cloud Aktif" : "Mode Lokal"}'
                          : 'Islamic Education Management System • ${CloudSyncService.isConfigured ? "Cloud Aktif" : "Mode Lokal"}')
                      : 'Masuk Portal ${_roleTitle(_chosenPortal!)}',
                  institutionBadge: hasInstitution ? 'QALUNA TPQ' : 'QALUNA',
                  roleLabel: _chosenPortal == null ? 'Login Awal' : 'Ganti Portal',
                  roleIcon: _chosenPortal == null ? Icons.verified_user_outlined : Icons.arrow_back,
                  onSwitchRole: _chosenPortal == null
                      ? null
                      : _closePortal,
                ),
                QalunaOverlapBody(
                  child: SingleChildScrollView(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(20),
                    child: _chosenPortal == null
                        ? _buildWelcomeGateway(hasInstitution)
                        : _buildDedicatedRoleLogin(),
                  ),
                ),
              ],
            ),
      ),
    );
  }

  void _closePortal() => setState(() {
        _chosenPortal = null;
        _errorMsg = null;
        _pinCtrl.clear();
      });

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
          _gatewayCard(
            color: TPQTokens.surfaceSoftGold,
            title: 'Ustadz atau Wali Santri?',
            body:
                'Masuk dengan Google, lalu gabung ke TPQ memakai Kode Lembaga dari Kepala TPQ dan nomor WhatsApp yang didaftarkan di TPQ. Data anak / kelas Anda akan otomatis muncul.',
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _showJoinTpqDialog,
                  icon: const Icon(Icons.group_add_outlined),
                  label: const Text('Gabung ke TPQ'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _gatewayCard(
            color: TPQTokens.surfaceSoftEmerald,
            title: 'Kepala / Pengelola TPQ',
            body:
                'Daftarkan lembaga TPQ/Tahfidz Anda untuk mendapatkan Kode Lembaga & PIN Kepala, atau pulihkan data yang sudah ada.',
            children: [
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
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
                      label: const Text('Pulihkan', maxLines: 1, overflow: TextOverflow.ellipsis),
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
        ] else if (_isMemberDevice) ...[
          _gatewayCard(
            color: TPQTokens.surfaceSoftGold,
            title: 'Perangkat Ustadz / Wali Santri',
            body:
                'HP ini terhubung ke ${(_profile?['nama_tpq'] as String?) ?? 'TPQ'}. Tekan "Masuk dengan Akun Google" di atas memakai akun yang sama seperti saat bergabung.',
            children: const [],
          ),
        ] else ...[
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
            enabled: true,
          ),
          const SizedBox(height: 10),
          _portalCard(
            role: QalunaRole.ustadz,
            title: 'Ustadz / Ustadzah Penyimak',
            subtitle: 'Absen cepat, catat mengaji 1 tangan, periksa pembantu & murajaah',
            iconName: QalunaIconName.icRoleUstadz,
            bg: TPQTokens.surfaceSoftBlue,
            enabled: true,
          ),
          const SizedBox(height: 10),
          _portalCard(
            role: QalunaRole.wali,
            title: 'Wali Santri / Orang Tua',
            subtitle: 'Rapor harian, progres per ayat Juz 30/114 surat, piagam & bayar QRIS',
            iconName: QalunaIconName.icRoleWali,
            bg: TPQTokens.surfaceSoftGold,
            enabled: true,
          ),
          const SizedBox(height: 10),
          _portalCard(
            role: QalunaRole.mentor,
            title: 'Santri Senior / Mentor Sebaya',
            subtitle: 'Simak bacaan dasar adik kelas & kirim draf tervalidasi ke Ustadz',
            iconName: QalunaIconName.icRoleMentor,
            bg: TPQTokens.surfaceSoftGray,
            enabled: true,
          ),
        ],
      ],
    );
  }

  Widget _gatewayCard({
    required Color color,
    required String title,
    required String body,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(TPQTokens.radiusCard),
        border: Border.all(color: TPQTokens.borderCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(fontSize: 12.5, color: TPQTokens.textMuted)),
          if (children.isNotEmpty) const SizedBox(height: 12),
          ...children,
        ],
      ),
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
                  isExpanded: true,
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
                    isExpanded: true,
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
