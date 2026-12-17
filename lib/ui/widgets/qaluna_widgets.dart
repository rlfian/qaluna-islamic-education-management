import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/surah_lookup.dart';
import '../../theme/tpq_tokens.dart';
import 'account_privacy_sheet.dart';

export 'form_helpers.dart';

class _DiagonalEmeraldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = TPQTokens.brandEmeraldDark.withValues(alpha: 0.45);
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.58, 0)
      ..lineTo(size.width * 0.25, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class QalunaHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String roleLabel;
  final IconData roleIcon;
  final String? institutionBadge;
  final VoidCallback? onSwitchRole;
  final List<Widget> actions;

  const QalunaHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.roleLabel,
    this.roleIcon = Icons.logout,
    this.institutionBadge,
    this.onSwitchRole,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [TPQTokens.brandEmeraldDeep, TPQTokens.brandEmeraldMid],
        ),
      ),
      child: CustomPaint(
        painter: _DiagonalEmeraldPainter(),
        child: Padding(
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 12,
            left: 18,
            right: 18,
            bottom: 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified, size: 16, color: TPQTokens.brandGoldFab),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      (institutionBadge ?? 'QALUNA').toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: TPQTokens.brandGoldFab,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  ...actions,
                  IconButton(
                    onPressed: () => showAccountPrivacySheet(context),
                    icon: const Icon(Icons.privacy_tip_outlined, color: Colors.white, size: 22),
                    tooltip: 'Akun & Privasi',
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: onSwitchRole,
                    borderRadius: BorderRadius.circular(TPQTokens.radiusPill),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 36),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: TPQTokens.surfaceOnHeaderPill,
                        borderRadius: BorderRadius.circular(TPQTokens.radiusPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(roleIcon, size: 15, color: TPQTokens.brandGoldFab),
                          const SizedBox(width: 5),
                          Text(
                            roleLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: TPQTokens.textOnHeaderSub,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

/// Curved overlapping white body matching FigCraft `cornerRadius: [28, 28, 0, 0]`.
class QalunaOverlapBody extends StatelessWidget {
  final Widget child;
  const QalunaOverlapBody({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Transform.translate(
        offset: const Offset(0, -14),
        child: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: TPQTokens.surfaceScreen,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          clipBehavior: Clip.antiAlias,
          // Ink effects are painted on the nearest Material.
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}

/// FigCraft Emerald Bottom Navigation Bar with center Gold '+' FAB.
class QalunaFigcraftBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onCenterFabTap;
  final List<({IconData icon, String label})> items;

  const QalunaFigcraftBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onCenterFabTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final leftItems = items.sublist(0, (items.length / 2).ceil());
    final rightItems = items.sublist((items.length / 2).ceil());

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          // Keeps the FAB inside the Stack; anything outside it ignores taps.
          margin: const EdgeInsets.only(top: 22),
          padding: EdgeInsets.only(
            top: 8,
            bottom: MediaQuery.of(context).padding.bottom + 8,
            left: 8,
            right: 8,
          ),
          decoration: const BoxDecoration(
            color: TPQTokens.brandEmeraldDeep,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Row(
            children: [
              ...leftItems.asMap().entries.map(
                    (e) => Expanded(child: _navItem(e.key, e.value)),
                  ),
              const SizedBox(width: 60),
              ...rightItems.asMap().entries.map(
                    (e) => Expanded(child: _navItem(leftItems.length + e.key, e.value)),
                  ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          child: Material(
            color: TPQTokens.brandGoldFab,
            shape: const CircleBorder(),
            elevation: 4,
            child: InkWell(
              onTap: onCenterFabTap,
              customBorder: const CircleBorder(),
              child: const SizedBox(
                width: 54,
                height: 54,
                child: Icon(Icons.add, color: TPQTokens.textDark, size: 30),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _navItem(int idx, ({IconData icon, String label}) item) {
    final selected = idx == currentIndex;
    final color = selected ? TPQTokens.brandGoldFab : Colors.white.withValues(alpha: 0.78);
    return InkWell(
      onTap: () => onTap(idx),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(item.icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// FigCraft KPI Card with colored status pill inside.
class KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String? badge;
  final Color bgColor;
  final Color accentColor;
  final IconData icon;
  final Widget? customIcon;
  final VoidCallback? onTap;

  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.customIcon,
    this.badge,
    this.bgColor = TPQTokens.surfaceSoftEmerald,
    this.accentColor = TPQTokens.brandGreenText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(TPQTokens.radiusCard),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: TPQTokens.surfaceCard,
          borderRadius: BorderRadius.circular(TPQTokens.radiusCard),
          border: Border.all(color: TPQTokens.borderCard),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: TPQTokens.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                customIcon ?? Icon(icon, size: 16, color: accentColor),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(TPQTokens.radiusChip),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (badge != null)
                    Text(
                      badge!,
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FigcraftMenuRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? customIcon;
  final Color iconBg;
  final Color iconFg;
  final VoidCallback onTap;

  const FigcraftMenuRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.customIcon,
    required this.iconBg,
    required this.iconFg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(TPQTokens.radiusCard),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: TPQTokens.surfaceCard,
          borderRadius: BorderRadius.circular(TPQTokens.radiusCard),
          border: Border.all(color: TPQTokens.borderCard),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(child: customIcon ?? Icon(icon, color: iconFg, size: 22)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: TPQTokens.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: TPQTokens.textMuted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward, size: 18, color: TPQTokens.brandEmeraldDeep),
          ],
        ),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const StatusBadge({
    super.key,
    required this.text,
    this.background = TPQTokens.surfaceSoftEmerald,
    this.foreground = TPQTokens.brandGreenText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(TPQTokens.radiusChip),
      ),
      child: Text(
        text.replaceAll('_', ' '),
        style: TextStyle(
          color: foreground,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// D11 Empty state card
class EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: TPQTokens.surfaceCard,
        borderRadius: BorderRadius.circular(TPQTokens.radiusCard),
        border: Border.all(color: TPQTokens.borderCard),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: TPQTokens.surfaceSoftEmerald,
            child: Icon(icon, color: TPQTokens.brandEmeraldDeep, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: TPQTokens.textDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: TPQTokens.textMuted),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

/// D12 Friendly error helper banner
class FriendlyErrorBanner extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;

  const FriendlyErrorBanner({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TPQTokens.surfaceSoftCoral,
        borderRadius: BorderRadius.circular(TPQTokens.radiusCard),
        border: Border.all(color: TPQTokens.brandCoral.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: TPQTokens.brandCoralText),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: TPQTokens.brandCoralText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: const TextStyle(fontSize: 12, color: TPQTokens.textDark),
                ),
              ],
            ),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}

/// D7 Surat, Jilid, Tadarus & Doa Picker Bottom Sheet
class MateriSelection {
  final String metodeBacaan;
  final int? nomorSurat;
  final String suratAtauJilid;

  const MateriSelection({
    required this.metodeBacaan,
    this.nomorSurat,
    required this.suratAtauJilid,
  });
}

Future<MateriSelection?> showMateriPickerSheet(
  BuildContext context, {
  required String initialMetode,
}) {
  return showModalBottomSheet<MateriSelection>(
    context: context,
    isScrollControlled: true,
    backgroundColor: TPQTokens.surfaceScreen,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _MateriPickerSheet(initialMetode: initialMetode),
  );
}

class _MateriPickerSheet extends StatefulWidget {
  final String initialMetode;
  const _MateriPickerSheet({required this.initialMetode});

  @override
  State<_MateriPickerSheet> createState() => _MateriPickerSheetState();
}

class _MateriPickerSheetState extends State<_MateriPickerSheet> {
  late String _metode;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _metode = widget.initialMetode;
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.trim().toLowerCase();
    final filteredSurah = SurahLookup.all
        .where((s) =>
            q.isEmpty ||
            s.nama.toLowerCase().contains(q) ||
            s.nomor.toString() == q)
        .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      maxChildSize: 0.94,
      builder: (context, scrollCtrl) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pilih Materi, Surat, atau Jilid',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: KurikulumMateri.semuaMetodeSetoran.map((m) {
                  final selected = m == _metode;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(KurikulumMateri.labelMetode(m)),
                      selected: selected,
                      onSelected: (_) => setState(() => _metode = m),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),
            if (KurikulumMateri.isQuranAyatBased(_metode)) ...[
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Cari nama atau nomor surat (1-114)...',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _search = v),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.separated(
                  controller: scrollCtrl,
                  itemCount: filteredSurah.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, idx) {
                    final s = filteredSurah[idx];
                    return ListTile(
                      minVerticalPadding: 10,
                      leading: CircleAvatar(
                        backgroundColor: TPQTokens.surfaceSoftEmerald,
                        child: Text(
                          '${s.nomor}',
                          style: const TextStyle(
                            color: TPQTokens.brandEmeraldDeep,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      title: Text(
                        s.nama,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('${s.jumlahAyat} ayat • Juz ${s.juzAwal}'),
                      onTap: () => Navigator.pop(
                        context,
                        MateriSelection(
                          metodeBacaan: _metode,
                          nomorSurat: s.nomor,
                          suratAtauJilid: s.nama,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ] else if (_metode == 'DOA_HARIAN' ||
                _metode == 'HADITS' ||
                _metode == 'PRAKTIK_IBADAH') ...[
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  children: (_metode == 'DOA_HARIAN'
                          ? KurikulumMateri.daftarDoaHarian
                          : _metode == 'HADITS'
                              ? KurikulumMateri.daftarHadits
                              : KurikulumMateri.daftarPraktikIbadah)
                      .map(
                        (item) => ListTile(
                          title: Text(item, style: const TextStyle(fontWeight: FontWeight.w600)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.pop(
                            context,
                            MateriSelection(metodeBacaan: _metode, suratAtauJilid: item),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ] else ...[
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  children: List.generate(6, (i) => i + 1).map((jilid) {
                    final label = '${KurikulumMateri.labelMetode(_metode)} Jilid $jilid';
                    return ListTile(
                      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pop(
                        context,
                        MateriSelection(metodeBacaan: _metode, suratAtauJilid: label),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
