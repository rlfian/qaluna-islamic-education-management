import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'data/database_helper.dart';
import 'services/tpq_repository.dart';
import 'theme/qaluna_theme.dart';
import 'ui/screens/kepala_shell.dart';
import 'ui/screens/mentor_shell.dart';
import 'ui/screens/setup_wizard_screen.dart';
import 'ui/screens/ustadz_shell.dart';
import 'ui/screens/wali_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await DatabaseHelper.instance.database;
  final repo = TpqRepository(db);
  // Silent background maintenance: prune expired .m4a audio clips > retention_days
  await repo.cleanupExpiredAudioFiles();
  runApp(QalunaApp(repo: repo));
}

class QalunaApp extends StatelessWidget {
  final TpqRepository repo;
  final QalunaRole? initialRole;

  const QalunaApp({
    super.key,
    required this.repo,
    this.initialRole,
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
      home: _QalunaRootRouter(repo: repo, initialRole: initialRole),
    );
  }
}

class _QalunaRootRouter extends StatefulWidget {
  final TpqRepository repo;
  final QalunaRole? initialRole;

  const _QalunaRootRouter({required this.repo, this.initialRole});

  @override
  State<_QalunaRootRouter> createState() => _QalunaRootRouterState();
}

class _QalunaRootRouterState extends State<_QalunaRootRouter> {
  bool _checking = true;
  bool _needsSetup = true;
  QalunaRole _role = QalunaRole.kepala;

  @override
  void initState() {
    super.initState();
    if (widget.initialRole != null) {
      _role = widget.initialRole!;
    }
    _checkProfile();
  }

  Future<void> _checkProfile() async {
    final profile = await widget.repo.getProfile();
    if (!mounted) return;
    setState(() {
      _needsSetup = profile == null;
      _checking = false;
    });
  }

  Future<void> _showRoleSwitcher() async {
    final picked = await showModalBottomSheet<QalunaRole>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ganti Peran Pengguna QALUNA',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.admin_panel_settings),
                title: const Text('Kepala / Admin / Bendahara TPQ'),
                onTap: () => Navigator.pop(ctx, QalunaRole.kepala),
              ),
              ListTile(
                leading: const Icon(Icons.menu_book),
                title: const Text('Ustadz / Ustadzah Penyimak'),
                onTap: () => Navigator.pop(ctx, QalunaRole.ustadz),
              ),
              ListTile(
                leading: const Icon(Icons.family_restroom),
                title: const Text('Wali Santri / Orang Tua'),
                onTap: () => Navigator.pop(ctx, QalunaRole.wali),
              ),
              ListTile(
                leading: const Icon(Icons.school),
                title: const Text('Santri Senior / Mentor Sebaya'),
                onTap: () => Navigator.pop(ctx, QalunaRole.mentor),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _role = picked);
    }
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
        onCompleted: (role) {
          setState(() {
            _role = role;
            _needsSetup = false;
          });
        },
      );
    }
    return switch (_role) {
      QalunaRole.kepala => KepalaShell(repo: widget.repo, onSwitchRole: _showRoleSwitcher),
      QalunaRole.ustadz => UstadzShell(repo: widget.repo, onSwitchRole: _showRoleSwitcher),
      QalunaRole.wali => WaliShell(repo: widget.repo, onSwitchRole: _showRoleSwitcher),
      QalunaRole.mentor => MentorShell(repo: widget.repo, onSwitchRole: _showRoleSwitcher),
    };
  }
}
