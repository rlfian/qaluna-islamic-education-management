import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../services/auth_service.dart';
import '../../services/backup_sync_service.dart';
import '../../services/cloud_sync_service.dart';
import '../../services/tpq_repository.dart';
import '../../theme/warna.dart';
import '../widgets/account_privacy_sheet.dart';
import '../widgets/join_tpq_sheet.dart';
import '../widgets/qaluna_widgets.dart';
import 'kepala/lainnya_pages.dart' show mintaSandiCadangan;
import 'setup_wizard_screen.dart';
import 'welcome_view.dart';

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

  /// TPQs linked to the signed-in account; null while that is still unknown.
  int? _membershipCount;

  Map<String, Object?>? _profile;
  List<Map<String, Object?>> _ustadzList = [];
  List<Map<String, Object?>> _santriList = [];
  bool _hasKepalaPin = false;
  bool _hasMentorCode = false;
  bool _isMemberDevice = false;
  bool _kodeSalah = false;

  int? _selectedUstadzId;
  int? _selectedSantriId;

  final _scrollCtrl = ScrollController();
  final _kodeCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _newPinCtrl = TextEditingController();
  final _mentorNamaCtrl = TextEditingController();
  final _santriSearchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    await _loadData();
    // Signed in earlier but no TPQ data here yet, so check again for a TPQ.
    if (mounted && _profile == null && CloudSyncService.isLoggedIn) {
      await _afterCloudAuth(_googleEmailConnected ?? '');
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _kodeCtrl.dispose();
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
        _showError(_profile == null
            ? 'Belum siap. Tutup aplikasi, lalu buka lagi.'
            : 'Masuk dengan Google belum aktif di versi ini. Pilih peranmu di atas.');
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
        _showError('Belum bisa masuk dengan Google. Periksa internet, lalu coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  /// After Google / Email cloud auth: find this account's TPQ memberships and
  /// enter the right portal automatically (pulling the TPQ data first).
  Future<void> _afterCloudAuth(String email) async {
    setState(() {
      _googleEmailConnected = email;
      _membershipCount = null;
      _errorMsg = null;
      _submitting = true;
    });
    final List<CloudMembership> memberships;
    try {
      memberships = await CloudSyncService.fetchMembershipsForCurrentUser();
    } catch (e) {
      debugPrint('Membership check failed: $e');
      if (mounted) {
        _showError('Akun sudah masuk, tetapi data TPQ belum bisa diperiksa. Periksa koneksi internet lalu coba lagi.');
      }
      return;
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
    if (!mounted) return;
    setState(() => _membershipCount = memberships.length);
    final localKode = (_profile?['kode_tpq'] as String?)?.toUpperCase();
    final usable = localKode == null
        ? memberships
        : memberships.where((m) => m.kodeTpq.toUpperCase() == localKode).toList();

    if (usable.isEmpty) {
      // Without a local TPQ the page itself says so.
      if (_profile == null) return;
      setState(() {
        if (_isMemberDevice) {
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
                      contentPadding: EdgeInsets.zero,
                      title: Tx(_roleTitle(_roleFromName(g.first.role)), weight: w6),
                      subtitle: Tx.sub('${g.first.namaTpq}, ${g.first.kodeTpq}'),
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
  Future<void> _joinTpq() async {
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
          _showError('Belum bisa masuk dengan Google. Periksa internet, lalu coba lagi.');
        }
        return;
      } finally {
        if (mounted) setState(() => _submitting = false);
      }
    }
    if (!mounted) return;

    final hasil = await gabungTpq(context, 'QAL-${_kodeCtrl.text}');
    if (!mounted) return;
    if (hasil == HasilGabung.kodeSalah) {
      setState(() {
        _kodeSalah = true;
        _errorMsg = 'TPQ dengan kode QAL-${_kodeCtrl.text} tidak ditemukan. Cek huruf terakhirnya, lalu coba lagi.';
      });
    } else if (hasil == HasilGabung.berhasil) {
      await _afterCloudAuth(CloudSyncService.client?.auth.currentUser?.email ?? '');
    }
  }

  Future<void> _signOutAccount() async {
    setState(() => _submitting = true);
    await CloudSyncService.signOut();
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _googleEmailConnected = null;
      _membershipCount = null;
      _errorMsg = null;
    });
  }

  Future<void> _masukEmail() async {
    final email = await buka<String>(context, const _EmailPage());
    if (email != null && mounted) await _afterCloudAuth(email);
  }

  Future<void> _openSetupWizard() async {
    final session = await buka<LoginSession>(
      context,
      Builder(
        builder: (ctx) => SetupWizardScreen(repo: widget.repo, onCompleted: (s) => Navigator.pop(ctx, s)),
      ),
    );
    if (!mounted) return;
    if (session == null) {
      // Leaving halfway may have saved the TPQ already.
      await _loadData();
      return;
    }
    await AuthService.saveSessionJson(session.toJson());
    widget.onProfileChanged();
    widget.onLoggedIn(session);
  }

  Future<void> _restoreFromBak() async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty || files.first.path == null) return;
    final String raw;
    try {
      raw = utf8.decode(await File(files.first.path!).readAsBytes());
    } catch (_) {
      if (mounted) await showActionMessage(context, 'Berkas ini bukan cadangan QALUNA. Pilih berkas berakhiran .tpqbak.');
      return;
    }
    if (!mounted) return;
    final sandi = await mintaSandiCadangan(context);
    if (sandi == null) return;
    try {
      await BackupSyncService.restoreEncryptedTpqBak(widget.repo.db, bakJsonContent: raw, passphrase: sandi);
      widget.onProfileChanged();
      await _loadData();
      if (mounted) kabarkan(context, 'Data TPQ sudah kembali. Masuk sesuai peranmu.');
    } catch (_) {
      if (mounted) await showActionMessage(context, 'Cadangan tidak bisa dibuka. Periksa kata sandi dan berkasnya.');
    }
  }

  Future<void> _setupAsMentorDevice() async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty || files.first.path == null) return;
    try {
      final raw = utf8.decode(await File(files.first.path!).readAsBytes());
      final map = jsonDecode(raw) as Map<String, dynamic>;
      await BackupSyncService.importTpqRoster(widget.repo.db, raw);
      await widget.repo.upsertProfile(namaTpq: (map['nama_tpq'] as String?) ?? 'TPQ');
      await _completeLogin(LoginSession(
        role: QalunaRole.mentor,
        mentorNama: CloudSyncService.accountName ?? 'Kakak pembantu',
        googleEmail: _googleEmailConnected,
      ));
    } catch (_) {
      if (mounted) {
        await showActionMessage(context, 'Berkas ini bukan daftar santri. Minta berkas .tpqroster dari HP ustadz.');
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
          _showError('Isi 4 sampai 6 angka.');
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
        _showError('Sidik jari belum aktif di HP ini. Pakai PIN.');
        return;
      }

      final pin = _pinCtrl.text.trim();
      if (pin.isEmpty) {
        _showError('Isi PIN dulu.');
        return;
      }
      final ok = await AuthService.verifyKepalaPin(pin);
      if (!ok) {
        _showError('PIN-nya belum cocok. Coba lagi.');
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
      _showError('Pilih namamu dulu.');
      return;
    }
    final pin = _pinCtrl.text.trim();
    if (pin.isEmpty) {
      _showError('Isi PIN dulu.');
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
        _showError('PIN-nya belum cocok. Coba lagi.');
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
      _showError('Pilih nama anakmu dulu.');
      return;
    }
    final s = _santriList.firstWhere((e) => e['id'] == _selectedSantriId);
    final wa = (s['no_wa_wali'] as String?) ?? '';
    final pinRapor = (s['pin_rapor'] as String?) ?? '';
    if (pinRapor.isEmpty && wa.length < 4) {
      _showError('Nomor WA wali ${s['nama']} belum dicatat. Minta Kepala TPQ mengisinya.');
      return;
    }

    final input = _pinCtrl.text.trim();
    if (input.length != 4) {
      _showError('Isi 4 angkanya dulu.');
      return;
    }

    final expectedWaLast4 = wa.length >= 4 ? wa.substring(wa.length - 4) : '';
    final matchesPin = pinRapor.isNotEmpty && input == pinRapor;
    final matchesWa = expectedWaLast4.isNotEmpty && input == expectedWaLast4;
    if (!matchesPin && !matchesWa) {
      _pinCtrl.clear();
      _showError('Angkanya belum cocok. Coba lagi.');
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
      _showError('Tulis namamu dulu.');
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
          _showError('Kodenya belum cocok. Tanya ustadz.');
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
    // An account is required, except in a build that has no cloud to sign in to.
    final tanpaTpq = _profile == null;
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (tanpaTpq && _googleEmailConnected == null && CloudSyncService.isCloudBuild) {
      return Scaffold(
        body: WelcomeView(
          controller: _scrollCtrl,
          busy: _submitting,
          errorMessage: _errorMsg,
          onGoogle: _handleGoogleSignIn,
          onEmail: _masukEmail,
        ),
      );
    }
    if (tanpaTpq) return _punyaKode();
    return PopScope(
      canPop: _chosenPortal == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closePortal();
      },
      child: _chosenPortal == null ? _pilihPeran() : _masukPeran(_chosenPortal!),
    );
  }

  void _closePortal() => setState(() {
        _chosenPortal = null;
        _errorMsg = null;
        _pinCtrl.clear();
      });

  String _roleTitle(QalunaRole r) => switch (r) {
        QalunaRole.kepala => 'Kepala TPQ',
        QalunaRole.ustadz => 'Ustadz atau ustadzah',
        QalunaRole.wali => 'Wali santri',
        QalunaRole.mentor => 'Santri senior',
      };

  Widget _galat() => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Semantics(liveRegion: true, child: Tx(_errorMsg!, weight: w6, color: context.w.danger)),
      );

  Widget _polos(Widget bilah, List<Widget> children) => Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            bilah,
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollCtrl,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
              ),
            ),
          ],
        ),
      );

  /// Signed in, but this phone has no TPQ data yet.
  Widget _punyaKode() {
    final cloud = CloudSyncService.isCloudBuild;
    final jumlah = cloud ? _membershipCount : 0;
    final (judul, isi) = _submitting
        ? ('Memeriksa TPQ-mu', 'Tunggu sebentar.')
        : switch (jumlah) {
            0 => cloud
                ? ('Punya kode dari TPQ?', 'Minta ke Kepala TPQ. Bentuknya seperti QAL-10BR.')
                : ('Mulai dengan TPQ-mu', 'Data disimpan di HP ini saja.'),
            null => ('Belum bisa memeriksa TPQ-mu', 'Pastikan HP tersambung ke internet, lalu coba lagi.'),
            _ => ('TPQ-mu sudah ketemu', 'Lanjutkan untuk membukanya di HP ini.'),
          };
    return _polos(
      SafeArea(
        bottom: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
            child: Row(
              children: [
                Expanded(child: Tx.sub(_googleEmailConnected ?? 'Tanpa akun', maxLines: 1)),
                if (_googleEmailConnected != null)
                  Tautan('Keluar', _submitting ? null : _signOutAccount, color: context.w.ink),
              ],
            ),
          ),
        ),
      ),
      [
        Tx(judul, size: 28, weight: w8),
        const SizedBox(height: 8),
        Tx.sub(isi),
        const SizedBox(height: 24),
        if (_submitting)
          const Center(child: CircularProgressIndicator())
        else if (jumlah == 0) ...[
          if (cloud) ..._isianKode(),
          if (!_kodeSalah) ...[
            RuledRow(
              leading: const QIcon(Ikon.plus),
              title: 'Daftarkan TPQ baru',
              subtitle: 'Untuk kepala atau pengelola',
              onTap: _openSetupWizard,
            ),
            RuledRow(
              leading: const QIcon(Ikon.repeat),
              title: 'Pulihkan data',
              subtitle: 'Pindah dari HP lama',
              onTap: _restoreFromBak,
            ),
            RuledRow(
              leading: const QIcon(Ikon.people),
              title: 'Bantu menyimak',
              subtitle: 'Untuk santri senior',
              onTap: _setupAsMentorDevice,
            ),
            // Google Play: an account must be deletable without joining a TPQ.
            if (_googleEmailConnected != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Tautan('Akun dan privasi', () => showAccountPrivacySheet(context), rapat: true),
              ),
          ],
        ] else ...[
          Btn(jumlah == null ? 'Coba lagi' : 'Buka TPQ', () => _afterCloudAuth(_googleEmailConnected ?? '')),
          if (_errorMsg != null) _galat(),
        ],
      ],
    );
  }

  List<Widget> _isianKode() {
    final w = context.w;
    final penuh = _kodeCtrl.text.length == 4;
    return [
      Row(
        children: [
          Tx('QAL', size: 20, weight: w7, color: w.sub),
          const SizedBox(width: 8),
          Tx('-', size: 20, color: w.sub),
          const SizedBox(width: 8),
          Expanded(
            child: KotakKode(
              controller: _kodeCtrl,
              label: 'Kode TPQ, 4 huruf atau angka setelah QAL',
              angka: false,
              error: _kodeSalah,
              onChanged: (_) => setState(() {
                _kodeSalah = false;
                _errorMsg = null;
              }),
            ),
          ),
        ],
      ),
      if (_errorMsg != null) _galat(),
      const SizedBox(height: 16),
      Btn(_kodeSalah ? 'Coba lagi' : 'Lanjut', penuh ? _joinTpq : null),
      if (_kodeSalah) ...[
        const SizedBox(height: 8),
        Btn(
          'Tanya Kepala TPQ lewat WA',
          () => SharePlus.instance.share(ShareParams(
            text: "Assalamu'alaikum, saya mau bergabung di QALUNA tetapi kode QAL-${_kodeCtrl.text} tidak ditemukan. "
                'Kode TPQ kita yang benar apa, ya?',
          )),
          line: true,
        ),
      ],
      const SizedBox(height: 36),
      if (!_kodeSalah) const JudulBagian('Tidak punya kode'),
    ];
  }

  /// The TPQ is on this phone, nobody is signed in to a role.
  Widget _pilihPeran() => _polos(
        BilahBeranda(title: _profile!['nama_tpq'] as String, subtitle: 'Kode ${_profile!['kode_tpq'] ?? '-'}'),
        [
          Tx(_isMemberDevice ? 'Masuk lagi' : 'Masuk sebagai siapa?', size: 28, weight: w8),
          const SizedBox(height: 8),
          if (_isMemberDevice) ...[
            const Tx.sub('Pakai akun Google yang sama seperti saat bergabung.'),
            const SizedBox(height: 16),
          ] else ...[
            for (final (role, ket) in const [
              (QalunaRole.kepala, 'Data santri, jadwal, infaq, dan kas'),
              (QalunaRole.ustadz, 'Absen dan simak setoran'),
              (QalunaRole.wali, 'Rapor, hafalan, dan infaq anak'),
              (QalunaRole.mentor, 'Bantu menyimak adik kelas'),
            ])
              RuledRow(
                title: _roleTitle(role),
                subtitle: ket,
                padding: 14,
                onTap: () => setState(() {
                  _chosenPortal = role;
                  _errorMsg = null;
                  _pinCtrl.clear();
                }),
              ),
            const SizedBox(height: 24),
          ],
          if (CloudSyncService.isConfigured) ...[
            Btn('Masuk dengan Google', _handleGoogleSignIn, line: !_isMemberDevice, busy: _submitting),
            const SizedBox(height: 4),
            Center(child: Tautan('Masuk dengan email', _submitting ? null : _masukEmail)),
          ],
          if (_errorMsg != null) _galat(),
        ],
      );

  Widget _masukPeran(QalunaRole role) {
    final baru = role == QalunaRole.kepala && !_hasKepalaPin;
    final kosong = role == QalunaRole.ustadz && _ustadzList.isEmpty || role == QalunaRole.wali && _santriList.isEmpty;
    final (judul, isi) = switch (role) {
      QalunaRole.kepala => baru
          ? ('Buat PIN kepala', '4 sampai 6 angka. PIN ini menjaga data TPQ di HP ini.')
          : ('PIN kepala berapa?', 'PIN yang kamu buat saat mendaftarkan TPQ.'),
      QalunaRole.ustadz => ('Ustadz siapa?', 'Pilih namamu, lalu isi PIN. Kalau belum punya, pakai PIN kepala.'),
      QalunaRole.wali => ('Anaknya siapa?', 'Pilih namanya, lalu isi 4 angka terakhir nomor WA-mu atau PIN rapor.'),
      QalunaRole.mentor => ('Namamu siapa?', 'Tertulis di setiap catatan yang kamu kirim ke ustadz.'),
    };
    final masuk = switch (role) {
      QalunaRole.kepala => _loginKepala,
      QalunaRole.ustadz => _loginUstadz,
      QalunaRole.wali => _loginWali,
      QalunaRole.mentor => _loginMentor,
    };
    return Halaman(
      title: _roleTitle(role),
      onBack: _closePortal,
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      actions: [if (!kosong) Btn('Masuk', () => masuk(), busy: _submitting)],
      children: [
        Tx(judul, size: 28, weight: w8),
        const SizedBox(height: 8),
        if (kosong)
          Tx.sub(role == QalunaRole.ustadz
              ? 'Belum ada ustadz. Kepala TPQ menambahkannya di menu Santri.'
              : 'Belum ada santri. Kepala TPQ menambahkannya di menu Santri.')
        else
          Tx.sub(isi),
        const SizedBox(height: 24),
        if (!kosong)
          ...switch (role) {
            QalunaRole.kepala => [
                _isianPin(baru ? _newPinCtrl : _pinCtrl, baru ? 'PIN baru' : 'PIN kepala', masuk),
                if (!baru) ...[
                  const SizedBox(height: 8),
                  Center(child: Tautan('Pakai sidik jari', _submitting ? null : () => _loginKepala(useBiometric: true))),
                ],
              ],
            QalunaRole.ustadz => [
                for (final u in _ustadzList) _pilihNama(u, _selectedUstadzId, (id) => _selectedUstadzId = id),
                const SizedBox(height: 20),
                _isianPin(_pinCtrl, 'PIN', masuk),
              ],
            QalunaRole.wali => _isiWali(),
            QalunaRole.mentor => [
                Isian('Nama',
                    controller: _mentorNamaCtrl,
                    error: _hasMentorCode ? null : _errorMsg,
                    capitalization: TextCapitalization.words),
                if (_hasMentorCode) ...[
                  const SizedBox(height: 16),
                  Isian('Kode dari ustadz', controller: _pinCtrl, error: _errorMsg, obscure: true),
                ],
              ],
          },
      ],
    );
  }

  Widget _isianPin(TextEditingController c, String label, Future<void> Function() masuk) => Isian(
        label,
        controller: c,
        error: _errorMsg,
        obscure: true,
        keyboard: TextInputType.number,
        action: TextInputAction.done,
        formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
        onSubmitted: (_) => masuk(),
      );

  Widget _pilihNama(Map<String, Object?> r, int? terpilih, void Function(int id) pilih, [String? ket]) {
    final on = r['id'] == terpilih;
    return RuledRow(
      title: r['nama'] as String,
      subtitle: ket,
      trailing: SizedBox.square(
        dimension: 24,
        child: on ? QIcon(Ikon.check, color: context.w.brand, stroke: 2.4) : null,
      ),
      onTap: () => setState(() {
        pilih(r['id'] as int);
        _errorMsg = null;
      }),
    );
  }

  List<Widget> _isiWali() {
    final q = _santriSearchCtrl.text.trim().toLowerCase();
    final cocok = [
      for (final s in _santriList)
        if (q.isEmpty || (s['nama'] as String).toLowerCase().contains(q)) s,
    ];
    return [
      Isian(
        'Nama anak',
        controller: _santriSearchCtrl,
        hint: 'Cari namanya',
        onChanged: (_) => setState(() => _selectedSantriId = null),
      ),
      const SizedBox(height: 4),
      // A long list would push the number boxes far down.
      for (final s in cocok.take(5))
        _pilihNama(s, _selectedSantriId, (id) => _selectedSantriId = id, s['nama_wali'] as String?),
      if (cocok.isEmpty) const Tx.sub('Nama itu tidak ada. Coba sebagian namanya saja.'),
      const SizedBox(height: 20),
      const Tx('4 angka terakhir', weight: w6),
      const SizedBox(height: 8),
      KotakKode(controller: _pinCtrl, label: '4 angka terakhir nomor WA atau PIN rapor', error: _errorMsg != null),
      if (_errorMsg != null) _galat(),
    ];
  }
}

/// Email and password, for accounts that do not use Google. Ends with the
/// email address once signed in.
class _EmailPage extends StatefulWidget {
  const _EmailPage();
  @override
  State<_EmailPage> createState() => _EmailPageState();
}

class _EmailPageState extends State<_EmailPage> {
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  bool _daftar = false, _lihat = false, _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (_busy) return;
    final email = _email.text.trim(), sandi = _sandi.text;
    if (!email.contains('@') || sandi.length < 6) {
      setState(() => _error = 'Isi email dan kata sandi, paling sedikit 6 huruf.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    String? pesan;
    try {
      if (_daftar) {
        final res = await CloudSyncService.signUpWithEmail(email: email, password: sandi);
        if (res.session == null) pesan = 'Hampir selesai. Buka email dari QALUNA di $email, lalu masuk di sini.';
      } else {
        await CloudSyncService.signInWithEmail(email: email, password: sandi);
      }
    } catch (e) {
      debugPrint('Email sign-in failed: $e');
      final teks = '$e'.toLowerCase();
      pesan = teks.contains('invalid login')
          ? 'Email atau kata sandinya belum cocok.'
          : teks.contains('not confirmed')
              ? 'Buka dulu email konfirmasi dari QALUNA, lalu masuk lagi.'
              : teks.contains('already registered')
                  ? 'Email ini sudah punya akun. Pilih masuk.'
                  : 'Belum berhasil. Periksa internet, lalu coba lagi.';
    }
    if (!mounted) return;
    if (pesan == null) return Navigator.pop(context, email);
    setState(() {
      _busy = false;
      _error = pesan;
    });
  }

  @override
  Widget build(BuildContext context) => Halaman(
        title: _daftar ? 'Buat akun' : 'Masuk dengan email',
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        actions: [Btn(_daftar ? 'Buat akun' : 'Masuk', _kirim, busy: _busy)],
        children: [
          Isian('Email', controller: _email, enabled: !_busy, keyboard: TextInputType.emailAddress, action: TextInputAction.next),
          const SizedBox(height: 16),
          Isian(
            'Kata sandi',
            controller: _sandi,
            enabled: !_busy,
            obscure: !_lihat,
            error: _error,
            right: Tautan(_lihat ? 'Tutup' : 'Lihat', () => setState(() => _lihat = !_lihat)),
            onSubmitted: (_) => _kirim(),
          ),
          const SizedBox(height: 12),
          Center(
            child: Tautan(
              _daftar ? 'Sudah punya akun' : 'Belum punya akun',
              _busy
                  ? null
                  : () => setState(() {
                        _daftar = !_daftar;
                        _error = null;
                      }),
            ),
          ),
        ],
      );
}
