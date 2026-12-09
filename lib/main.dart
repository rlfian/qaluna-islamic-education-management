import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'data/database_helper.dart';
import 'services/auth_service.dart';
import 'services/cloud_sync_service.dart';
import 'services/tpq_repository.dart';
import 'theme/qaluna_theme.dart';
import 'ui/screens/kepala_shell.dart';
import 'ui/screens/login_screen.dart';
import 'ui/screens/mentor_shell.dart';
import 'ui/screens/setup_wizard_screen.dart';
import 'ui/screens/ustadz_shell.dart';
import 'ui/screens/wali_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CloudSyncService.initializeIfConfigured();
  final db = await DatabaseHelper.instance.database;
  final repo = TpqRepository(db);
  await repo.cleanupExpiredAudioFiles();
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
      theme: buildQalunaTheme(),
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
    if (_needsSetup) {
      return SetupWizardScreen(
        repo: widget.repo,
        onCompleted: (session) async {
          await AuthService.saveSessionJson(session.toJson());
          if (!mounted) return;
          setState(() {
            _session = session;
            _needsSetup = false;
          });
        },
        onRestoredNeedLogin: _logoutToLogin,
      );
    }
    final active = _session;
    if (active == null) {
      return LoginScreen(
        repo: widget.repo,
        onLoggedIn: (session) => setState(() => _session = session),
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
