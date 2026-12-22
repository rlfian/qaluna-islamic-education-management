import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'data/database_helper.dart';
import 'services/auth_service.dart';
import 'services/cloud_sync_service.dart';
import 'services/tpq_repository.dart';
import 'theme/qaluna_theme.dart';
import 'theme/warna.dart';
import 'ui/screens/kepala_shell.dart';
import 'ui/screens/login_screen.dart';
import 'ui/screens/mentor_shell.dart';
import 'ui/screens/ustadz_shell.dart';
import 'ui/screens/wali_shell.dart';

final _messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // A failed tap must never look like a dead button.
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Unhandled error: $error\n$stack');
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Terjadi kesalahan. Silakan coba lagi.')));
    return true;
  };
  await CloudSyncService.initializeIfConfigured();
  final db = await DatabaseHelper.instance.database;
  final repo = TpqRepository(db);
  await CloudSyncService.muatPengaturan();
  TpqRepository.onCloudSync = CloudSyncService.syncLocalToCloudInBackground;
  try {
    await repo.cleanupExpiredAudioFiles();
  } catch (e) {
    debugPrint('Audio cleanup failed: $e');
  }
  runApp(QalunaApp(repo: repo));
}

class QalunaApp extends StatelessWidget {
  final TpqRepository repo;
  final LoginSession? initialSession;

  const QalunaApp({
    super.key,
    required this.repo,
    this.initialSession,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QALUNA Islamic Education Management System',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      theme: buildQalunaTheme(),
      darkTheme: buildQalunaTheme(Warna.gelap),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('id', 'ID'),
        Locale('en', 'US'),
      ],
      home: _QalunaRootRouter(repo: repo, initialSession: initialSession),
    );
  }
}

class _QalunaRootRouter extends StatefulWidget {
  final TpqRepository repo;
  final LoginSession? initialSession;

  const _QalunaRootRouter({required this.repo, this.initialSession});

  @override
  State<_QalunaRootRouter> createState() => _QalunaRootRouterState();
}

class _QalunaRootRouterState extends State<_QalunaRootRouter> {
  bool _checking = true;
  bool _needsSetup = true;
  LoginSession? _session;

  @override
  void initState() {
    super.initState();
    _session = widget.initialSession;
    _checkProfile();
  }

  Future<void> _checkProfile() async {
    final profile = await widget.repo.getProfile();
    LoginSession? saved = _session;
    if (saved == null && profile != null) {
      final raw = await AuthService.loadSavedSessionJson();
      if (raw != null) {
        saved = LoginSession.fromJson(raw);
      }
    }
    if (saved != null && CloudSyncService.isLoggedIn) {
      // Refresh from the cloud in the background (setoran from other devices,
      // roster changes by the Kepala), then push local changes.
      unawaited(CloudSyncService.pullFromCloud(widget.repo)
          .then((_) => CloudSyncService.syncLocalToCloudInBackground(widget.repo))
          .catchError((Object e) => debugPrint('Cloud refresh error: $e')));
    }
    if (!mounted) return;
    setState(() {
      _needsSetup = profile == null;
      _session = saved;
      _checking = false;
    });
  }

  Future<void> _logoutToLogin() async {
    await AuthService.clearSession();
    await CloudSyncService.signOut();
    if (!mounted) return;
    setState(() {
      _session = null;
      _needsSetup = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final active = _session;
    if (active == null) {
      return LoginScreen(
        repo: widget.repo,
        needsSetup: _needsSetup,
        onLoggedIn: (session) => setState(() {
          _session = session;
          _needsSetup = false;
        }),
        onProfileChanged: _checkProfile,
      );
    }
    return switch (active.role) {
      QalunaRole.kepala => KepalaShell(repo: widget.repo, onSwitchRole: _logoutToLogin),
      QalunaRole.ustadz => UstadzShell(
          repo: widget.repo,
          onSwitchRole: _logoutToLogin,
          initialUstadzId: active.ustadzId,
          initialUstadzNama: active.ustadzNama,
        ),
      QalunaRole.wali => WaliShell(
          repo: widget.repo,
          onSwitchRole: _logoutToLogin,
          verifiedSantriId: active.waliSantriId,
        ),
      QalunaRole.mentor => MentorShell(
          repo: widget.repo,
          onSwitchRole: _logoutToLogin,
          initialMentorNama: active.mentorNama,
        ),
    };
  }
}
