import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/warna.dart';

/// QALUNA's own line icons, drawn on a 24 x 24 grid.
enum Ikon {
  home('M3 11 L12 3.5 L21 11 M5.5 9.2 L5.5 20 L18.5 20 L18.5 9.2'),
  people(
      'M9 11 C11.2 11 13 9.2 13 7 C13 4.8 11.2 3 9 3 C6.8 3 5 4.8 5 7 C5 9.2 6.8 11 9 11 Z M2 20 C2 16.5 5 14.5 9 14.5 C13 14.5 16 16.5 16 20 M16 3.6 C17.8 4 19 5.4 19 7.1 C19 8.8 17.8 10.2 16 10.6 M18.5 14.9 C20.7 15.7 22 17.4 22 20'),
  card('M4 4 L20 4 L20 20 L4 20 Z M4 9.3 L20 9.3 M4 14.6 L20 14.6 M9.3 4 L9.3 20 M14.6 4 L14.6 20'),
  ledger('M5 3.5 L19 3.5 L19 20.5 L5 20.5 Z M8.5 8 L15.5 8 M8.5 12 L15.5 12 M8.5 16 L12.5 16'),
  book('M12 6 C9.5 4.3 6.3 4 3 4.5 L3 19 C6.3 18.5 9.5 18.8 12 20.5 C14.5 18.8 17.7 18.5 21 19 L21 4.5 C17.7 4 14.5 4.3 12 6 Z M12 6 L12 20.5'),
  more('M4 7 L20 7 M4 12 L20 12 M4 17 L20 17'),
  check('M4.5 12.5 L10 18 L20 6.5'),
  back('M14.5 5 L7.5 12 L14.5 19'),
  next('M9.5 5 L16.5 12 L9.5 19'),
  down('M5 9.5 L12 16.5 L19 9.5'),
  search('M10.5 17.5 C14.4 17.5 17.5 14.4 17.5 10.5 C17.5 6.6 14.4 3.5 10.5 3.5 C6.6 3.5 3.5 6.6 3.5 10.5 C3.5 14.4 6.6 17.5 10.5 17.5 Z M15.5 15.5 L21 21'),
  plus('M12 4.5 L12 19.5 M4.5 12 L19.5 12'),
  minus('M4.5 12 L19.5 12'),
  close('M5.5 5.5 L18.5 18.5 M18.5 5.5 L5.5 18.5'),
  repeat(
      'M5 12 C5 8 8 5 12 5 C15 5 17.5 6.8 18.6 9.4 M19 4.5 L18.7 9.6 L13.8 9.2 M19 12 C19 16 16 19 12 19 C9 19 6.5 17.2 5.4 14.6 M5 19.5 L5.3 14.4 L10.2 14.8'),
  mic('M12 3 C10.3 3 9 4.3 9 6 L9 11 C9 12.7 10.3 14 12 14 C13.7 14 15 12.7 15 11 L15 6 C15 4.3 13.7 3 12 3 Z M5.5 11 C5.5 14.6 8.4 17.5 12 17.5 C15.6 17.5 18.5 14.6 18.5 11 M12 17.5 L12 21'),
  off('M4 4 L20 20 M7 17.5 L17 17.5 M7 17.5 C4.5 17.5 3 15.8 3 13.8 C3 11.8 4.5 10.3 6.5 10 M10 6.4 C13 5.4 16.6 7 17.2 10.4 C19.6 10.6 21 12.2 21 14 C21 15 20.6 15.9 20 16.5'),
  lock('M6 10.5 L18 10.5 L18 20 L6 20 Z M8.5 10.5 L8.5 7.5 C8.5 5.5 10 4 12 4 C14 4 15.5 5.5 15.5 7.5 L15.5 10.5'),
  del('M8 5.5 L21 5.5 L21 18.5 L8 18.5 L2.5 12 Z M11.5 9 L17 15 M17 9 L11.5 15'),
  send('M21 3.5 L3 10.5 L10 14 L13.5 21 Z M10 14 L21 3.5'),
  stamp('M5 20 L19 20 M6 16.5 L18 16.5 L18 13 L14 13 L14 9.5 C15 8.6 15.5 7.6 15.5 6.5 C15.5 4.6 14 3 12 3 C10 3 8.5 4.6 8.5 6.5 C8.5 7.6 9 8.6 10 9.5 L10 13 L6 13 Z');

  /// Absolute M, L, C and Z only.
  final String d;
  const Ikon(this.d);

  static final _paths = <Ikon, Path>{};

  Path get path => _paths.putIfAbsent(this, () {
        final p = Path();
        final t = d.split(' ');
        for (var i = 0; i < t.length;) {
          final c = t[i];
          if (c == 'Z') {
            p.close();
            i++;
            continue;
          }
          final x = double.parse(c.substring(1));
          double n(int k) => double.parse(t[i + k]);
          switch (c[0]) {
            case 'M':
              p.moveTo(x, n(1));
              i += 2;
            case 'L':
              p.lineTo(x, n(1));
              i += 2;
            default:
              p.cubicTo(x, n(1), n(2), n(3), n(4), n(5));
              i += 6;
          }
        }
        return p;
      });
}

class QIcon extends StatelessWidget {
  final Ikon ikon;
  final double size;
  final Color? color;
  final double stroke;

  const QIcon(this.ikon, {super.key, this.size = 24, this.color, this.stroke = 2});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _IkonPainter(ikon, color ?? IconTheme.of(context).color ?? context.w.ink, stroke),
      );
}

class _IkonPainter extends CustomPainter {
  final Ikon ikon;
  final Color color;
  final double stroke;
  const _IkonPainter(this.ikon, this.color, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final f = size.width / 24;
    canvas.scale(f);
    canvas.drawPath(
      ikon.path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke / f
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_IkonPainter old) => old.ikon != ikon || old.color != color || old.stroke != stroke;
}

/// Text in the design's scale: 14, 16, 20, 28, 40, 72, 120.
class Tx extends StatelessWidget {
  final String text;
  final double size;
  final FontWeight weight;
  final Color? color;
  final TextAlign? align;
  final int? maxLines;

  const Tx(this.text, {super.key, this.size = 16, this.weight = FontWeight.w400, this.color, this.align, this.maxLines});

  /// Secondary line in the muted colour.
  const factory Tx.sub(String text, {Key? key, double size, TextAlign? align, int? maxLines}) = _TxSub;

  @override
  Widget build(BuildContext context) => _text(color);

  Widget _text(Color? c) => Text(
        text,
        textAlign: align,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: size,
          height: size >= 72
              ? 1
              : size >= 28
                  ? 1.14
                  : size >= 20
                      ? 1.3
                      : 1.45,
          fontWeight: weight,
          color: c,
        ),
      );
}

class _TxSub extends Tx {
  const _TxSub(super.text, {super.key, super.size, super.align, super.maxLines});
  @override
  Widget build(BuildContext context) => _text(context.w.sub);
}

const w5 = FontWeight.w500, w6 = FontWeight.w600, w7 = FontWeight.w700, w8 = FontWeight.w800;

/// Icons in the status bar that stay readable on [background].
SystemUiOverlayStyle gayaStatus(Color background) =>
    (ThemeData.estimateBrightnessForColor(background) == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
        .copyWith(statusBarColor: Colors.transparent);

/// Filled or outlined button, full width unless [hug].
class Btn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool line;
  final bool hug;
  final Ikon? icon;
  final double height;
  final Color? fill;
  final Color? color;

  /// Shows [label] with a turning icon and ignores taps.
  final bool busy;

  /// Shrinks [label] rather than wrapping it, for half-width buttons.
  final bool satuBaris;

  const Btn(this.label, this.onTap,
      {super.key,
      this.satuBaris = false,
      this.line = false,
      this.hug = false,
      this.icon,
      this.height = 52,
      this.fill,
      this.color,
      this.busy = false});

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy) ...[_Putar(child: QIcon(Ikon.repeat, size: 20, color: line ? w.ink : w.paper)), const SizedBox(width: 8)]
        else if (icon != null) ...[Builder(builder: (_) => QIcon(icon!, size: 20)), const SizedBox(width: 8)],
        Flexible(
          child: satuBaris
              ? FittedBox(fit: BoxFit.scaleDown, child: Text(label))
              : Text(label, textAlign: TextAlign.center),
        ),
      ],
    );
    const rapat = WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8, vertical: 8));
    final min = WidgetStatePropertyAll(hug ? Size(48, height) : Size.fromHeight(height));
    final tap = busy ? () {} : onTap;
    final button = line
        ? OutlinedButton(
            style: ButtonStyle(
              minimumSize: min,
              padding: hug ? const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 8)) : rapat,
              foregroundColor: color == null ? null : WidgetStatePropertyAll(color),
              iconColor: color == null ? null : WidgetStatePropertyAll(color),
            ),
            onPressed: tap,
            child: child,
          )
        : ElevatedButton(
            style: ButtonStyle(
              minimumSize: min,
              padding: rapat,
              backgroundColor: fill == null ? null : WidgetStatePropertyAll(fill),
              foregroundColor: color == null ? null : WidgetStatePropertyAll(color),
              iconColor: color == null ? null : WidgetStatePropertyAll(color),
            ),
            onPressed: tap,
            child: child,
          );
    return busy ? IgnorePointer(child: button) : button;
  }
}

class _Putar extends StatefulWidget {
  final Widget child;
  const _Putar({required this.child});
  @override
  State<_Putar> createState() => _PutarState();
}

class _PutarState extends State<_Putar> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? widget.child : RotationTransition(turns: _c, child: widget.child);
}

/// Text-only button.
class Tautan extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color? color;

  /// Without side padding, so it lines up with the edge of a row.
  final bool rapat;

  const Tautan(this.label, this.onTap, {super.key, this.color, this.rapat = false});

  @override
  Widget build(BuildContext context) => TextButton(
        style: TextButton.styleFrom(
          foregroundColor: color ?? context.w.brand,
          padding: rapat ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 12),
        ),
        onPressed: onTap,
        child: Text(label),
      );
}

class IkonBtn extends StatelessWidget {
  final Ikon icon;
  final String label;
  final VoidCallback? onTap;
  final Color? color;

  const IkonBtn(this.icon, this.label, this.onTap, {super.key, this.color});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: label,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        onPressed: onTap,
        icon: QIcon(icon, color: color ?? context.w.ink),
      );
}

/// Top of a page opened from the bottom bar: one large title.
class BilahJudul extends StatelessWidget {
  final String title;
  final List<Widget> actions;

  const BilahJudul(this.title, {super.key, this.actions = const []});

  @override
  Widget build(BuildContext context) => _Bilah(
        padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
        children: [
          Expanded(child: Semantics(header: true, child: Tx(title, size: 28, weight: w8, maxLines: 2))),
          ...actions,
        ],
      );
}

/// Top of a page that goes back.
class BilahKembali extends StatelessWidget {
  final String title;
  final Widget? right;
  final VoidCallback? onBack;

  const BilahKembali(this.title, {super.key, this.right, this.onBack});

  @override
  Widget build(BuildContext context) => _Bilah(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        children: [
          IkonBtn(Ikon.back, 'Kembali', onBack ?? () => Navigator.maybePop(context)),
          const SizedBox(width: 4),
          Expanded(child: Semantics(header: true, child: Tx(title, size: 20, weight: w7, maxLines: 2))),
          ?right,
        ],
      );
}

/// Top of a home page: where you are, what day or class it is, and your account.
class BilahBeranda extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? right;

  const BilahBeranda({super.key, required this.title, required this.subtitle, this.right});

  @override
  Widget build(BuildContext context) => _Bilah(
        height: 64,
        padding: const EdgeInsets.fromLTRB(20, 4, 16, 4),
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Tx(title, size: 20, weight: w8, maxLines: 2),
                Tx.sub(subtitle, maxLines: 2),
              ],
            ),
          ),
          ?right,
        ],
      );
}

class _Bilah extends StatelessWidget {
  final double height;
  final EdgeInsets padding;
  final List<Widget> children;

  const _Bilah({this.height = 56, required this.padding, required this.children});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: gayaStatus(context.w.paper),
        child: Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Padding(padding: padding, child: Row(children: children)),
          ),
        ),
      );
}

/// Actions pinned to the bottom of a page.
class AksiBawah extends StatelessWidget {
  final List<Widget> children;

  /// False when a navigation bar sits underneath.
  final bool safeArea;

  const AksiBawah({super.key, required this.children, this.safeArea = true});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        decoration: BoxDecoration(color: context.w.paper, border: Border(top: BorderSide(color: context.w.line))),
        padding: EdgeInsets.fromLTRB(20, 12, 20, safeArea ? 12 + math.max(12, MediaQuery.paddingOf(context).bottom) : 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, c) in children.indexed) ...[if (i > 0) const SizedBox(height: 8), c],
          ],
        ),
      );
}

/// A page with a back arrow, scrolling content and optional pinned actions.
class Halaman extends StatelessWidget {
  final String title;
  final Widget? right;
  final List<Widget> children;
  final List<Widget> actions;
  final EdgeInsets padding;
  final Widget? above;
  final Widget? below;
  final ScrollController? controller;
  final VoidCallback? onBack;

  const Halaman({
    super.key,
    required this.title,
    this.right,
    required this.children,
    this.actions = const [],
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 24),
    this.above,
    this.below,
    this.controller,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(
          children: [
            BilahKembali(title, right: right, onBack: onBack),
            ?above,
            Expanded(
              child: SingleChildScrollView(
                controller: controller,
                padding: padding,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
              ),
            ),
            ?below,
            if (actions.isNotEmpty) AksiBawah(children: actions),
          ],
        ),
      );
}

/// Input with its label above it and help or an error below it.
class Isian extends StatelessWidget {
  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final FocusNode? focusNode;
  final String? help;
  final String? error;
  final String? hint;
  final Widget? right;
  final bool obscure;
  final bool autofocus;
  final bool enabled;
  final int minLines;
  final TextInputType? keyboard;
  final TextInputAction? action;
  final TextCapitalization capitalization;
  final List<TextInputFormatter>? formatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const Isian(
    this.label, {
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.help,
    this.error,
    this.hint,
    this.right,
    this.obscure = false,
    this.autofocus = false,
    this.enabled = true,
    this.minLines = 1,
    this.keyboard,
    this.action,
    this.capitalization = TextCapitalization.none,
    this.formatters,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The input carries the label for screen readers.
          ExcludeSemantics(child: Tx(label, weight: w6)),
          const SizedBox(height: 8),
          Semantics(
            label: label,
            child: TextFormField(
              controller: controller,
              initialValue: initialValue,
              focusNode: focusNode,
              autofocus: autofocus,
              enabled: enabled,
              obscureText: obscure,
              minLines: minLines,
              maxLines: obscure ? 1 : math.max(minLines, 1),
              keyboardType: keyboard,
              textInputAction: action,
              textCapitalization: capitalization,
              inputFormatters: formatters,
              onChanged: onChanged,
              onFieldSubmitted: onSubmitted,
              style: const TextStyle(fontSize: 16, height: 1.25, letterSpacing: 0),
              decoration: InputDecoration(
                hintText: hint,
                enabledBorder: _merah(context),
                focusedBorder: _merah(context),
                suffixIcon: right == null ? null : Padding(padding: const EdgeInsets.only(right: 4), child: right),
                suffixIconConstraints: const BoxConstraints(minHeight: 48),
              ),
            ),
          ),
          // Written under the box instead of by the field, which would indent it.
          if (error ?? help case final teks?) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: error != null,
              child: error == null ? Tx.sub(teks) : Tx(teks, weight: w6, color: context.w.danger),
            ),
          ],
        ],
      );

  InputBorder? _merah(BuildContext context) =>
      error == null ? null : Theme.of(context).inputDecorationTheme.errorBorder;
}

/// One option of a small set. The chosen one is filled and ticked.
class Pilihan extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback? onTap;
  final bool tick;
  final double padding;

  const Pilihan(this.label, this.on, this.onTap, {super.key, this.tick = true, this.padding = 16});

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: on ? w.ink : w.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: on ? BorderSide.none : BorderSide(color: w.ctl),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            padding: EdgeInsets.symmetric(horizontal: padding, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (on && tick) ...[QIcon(Ikon.check, size: 16, color: w.paper, stroke: 2.4), const SizedBox(width: 6)],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Tx(label, weight: on ? w7 : w5, color: on ? w.paper : w.ink),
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

/// Options that share the full width equally.
class PilihanBaris<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T? value;
  final ValueChanged<T> onChanged;
  final bool tick;
  final double padding;

  const PilihanBaris(this.options, this.value, this.onChanged, {super.key, this.tick = true, this.padding = 4});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (final (i, (v, label)) in options.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: Pilihan(label, v == value, () => onChanged(v), tick: tick, padding: padding)),
          ],
        ],
      );
}

/// A setting that is on or off; the whole row can be tapped.
class SakelarBaris extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Colour of text and outline on a book cover.
  final Color? onCover;
  final bool ruled;

  const SakelarBaris(this.title, this.value, this.onChanged, {super.key, this.subtitle, this.onCover, this.ruled = false});

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return MergeSemantics(
      child: Semantics(
        toggled: value,
        child: InkWell(
          onTap: onChanged == null ? null : () => onChanged!(!value),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: EdgeInsets.symmetric(vertical: ruled ? 12 : 0),
            decoration: ruled ? BoxDecoration(border: Border(bottom: BorderSide(color: w.line))) : null,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Tx(title, weight: subtitle == null ? FontWeight.w400 : w6, color: onCover),
                      if (subtitle != null) Tx.sub(subtitle!),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _rel(w),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _rel(Warna w) {
    final cover = onCover;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 52,
      height: 32,
      padding: const EdgeInsets.all(4),
      alignment: value ? Alignment.centerRight : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: cover != null ? (value ? cover : null) : (value ? w.brand : w.ctl),
        border: cover != null ? Border.all(color: cover, width: 2) : null,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: cover != null ? 20 : 24,
        height: cover != null ? 20 : 24,
        decoration: BoxDecoration(
          color: cover == null
              ? w.paper
              : value
                  ? const Color(0xFF0B4A37)
                  : cover,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

/// Minus, a number, plus. Holding a button repeats; tapping the number types it.
class Pengatur extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int? max;
  final Color? color;
  final double size;
  final double button;

  const Pengatur(this.label, this.value, this.onChanged,
      {super.key, this.min = 1, this.max, this.color, this.size = 72, this.button = 56});

  Future<void> _ketik(BuildContext context) async {
    final ctrl = TextEditingController(text: '$value')
      ..selection = TextSelection(baseOffset: 0, extentOffset: '$value'.length);
    final n = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: Isian(
          max == null ? 'Nomor $label'.toLowerCase().replaceFirst('n', 'N') : 'Antara $min dan $max',
          controller: ctrl,
          autofocus: true,
          keyboard: TextInputType.number,
          formatters: [FilteringTextInputFormatter.digitsOnly],
          onSubmitted: (v) => Navigator.pop(ctx, int.tryParse(v)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)), child: const Text('Pakai')),
        ],
      ),
    );
    if (n != null) onChanged(n.clamp(min, max ?? 999));
  }

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.w.ink;
    return Column(
      children: [
        Tx(label, weight: w6, color: c),
        const SizedBox(height: 4),
        Row(
          children: [
            _TombolUlang(Ikon.minus, 'Kurangi $label', c, button, value > min ? () => onChanged(value - 1) : null),
            Expanded(
              child: Semantics(
                button: true,
                label: '$label $value, ketuk untuk mengetik',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _ketik(context),
                  child: SizedBox(
                    height: size * 1.14,
                    child: FittedBox(fit: BoxFit.scaleDown, child: Tx('$value', size: size, weight: w8, color: c)),
                  ),
                ),
              ),
            ),
            _TombolUlang(
                Ikon.plus, 'Tambah $label', c, button, max == null || value < max! ? () => onChanged(value + 1) : null),
          ],
        ),
      ],
    );
  }
}

class _TombolUlang extends StatefulWidget {
  final Ikon icon;
  final String label;
  final Color color;
  final double size;
  final VoidCallback? onTap;

  const _TombolUlang(this.icon, this.label, this.color, this.size, this.onTap);

  @override
  State<_TombolUlang> createState() => _TombolUlangState();
}

class _TombolUlangState extends State<_TombolUlang> {
  bool _tahan = false;

  Future<void> _ulang() async {
    _tahan = true;
    while (_tahan && mounted && widget.onTap != null) {
      widget.onTap!();
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.onTap == null ? widget.color.withValues(alpha: 0.4) : widget.color;
    return Tooltip(
      message: widget.label,
      triggerMode: TooltipTriggerMode.manual,
      child: Material(
        color: Colors.transparent,
        shape: CircleBorder(side: BorderSide(color: c, width: 2)),
        clipBehavior: Clip.antiAlias,
        child: GestureDetector(
          onLongPressStart: (_) => _ulang(),
          onLongPressEnd: (_) => _tahan = false,
          onLongPressCancel: () => _tahan = false,
          child: InkWell(
            onTap: widget.onTap,
            child: SizedBox.square(dimension: widget.size, child: Center(child: QIcon(widget.icon, color: c))),
          ),
        ),
      ),
    );
  }
}

/// Number keys. [onKey] gets the digits, or an empty string for delete.
class PapanAngka extends StatelessWidget {
  final ValueChanged<String> onKey;

  /// Text of the key left of 0; none when null.
  final String? kiri;
  final double gap;

  const PapanAngka({super.key, required this.onKey, this.kiri, this.gap = 0});

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, r) in [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
            [kiri, '0', ''],
          ].indexed) ...[
            if (i > 0) SizedBox(height: gap),
            Row(
              children: [
                for (final (j, k) in r.indexed) ...[if (j > 0) const SizedBox(width: 8), Expanded(child: _key(k))],
              ],
            ),
          ],
        ],
      );

  Widget _key(String? k) => k == null
      ? const SizedBox(height: 56)
      : Semantics(
          button: true,
          label: k.isEmpty ? 'Hapus' : k,
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              HapticFeedback.selectionClick();
              onKey(k);
            },
            child: SizedBox(
              height: 56,
              child: Center(
                child: k.isEmpty ? const QIcon(Ikon.del) : FittedBox(child: Tx(k, size: 28, weight: w6)),
              ),
            ),
          ),
        );
}

/// One box per character over a single hidden input.
class KotakKode extends StatefulWidget {
  final TextEditingController controller;
  final int length;
  final bool error;

  /// Shows dots instead of characters.
  final bool rahasia;
  final bool angka;
  final bool autofocus;
  final double height;

  /// Fixed box width; the boxes share the full width when null.
  final double? width;
  final String label;
  final ValueChanged<String>? onChanged;

  const KotakKode({
    super.key,
    required this.controller,
    required this.label,
    this.length = 4,
    this.error = false,
    this.rahasia = false,
    this.angka = true,
    this.autofocus = false,
    this.height = 64,
    this.width,
    this.onChanged,
  });

  @override
  State<KotakKode> createState() => _KotakKodeState();
}

class _KotakKodeState extends State<KotakKode> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_ulang);
    widget.controller.addListener(_ulang);
  }

  void _ulang() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_ulang);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    final boxes = Row(
      mainAxisSize: widget.width == null ? MainAxisSize.max : MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          widget.width == null
              ? Expanded(child: _kotak(context, i, text))
              : SizedBox(width: widget.width, child: _kotak(context, i, text)),
        ],
      ],
    );
    return Stack(
      children: [
        ExcludeSemantics(child: boxes),
        Positioned.fill(
          child: Semantics(
            label: widget.label,
            child: Opacity(
              opacity: 0,
              alwaysIncludeSemantics: true,
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                autofocus: widget.autofocus,
                expands: true,
                maxLines: null,
                minLines: null,
                showCursor: false,
                enableInteractiveSelection: false,
                enableSuggestions: false,
                autocorrect: false,
                keyboardType: widget.angka ? TextInputType.number : TextInputType.visiblePassword,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(widget.angka ? RegExp('[0-9]') : RegExp('[0-9A-Za-z]')),
                  LengthLimitingTextInputFormatter(widget.length),
                  if (!widget.angka)
                    TextInputFormatter.withFunction((_, n) => n.copyWith(text: n.text.toUpperCase())),
                ],
                onChanged: widget.onChanged,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _kotak(BuildContext context, int i, String text) {
    final w = context.w;
    final sekarang = i == text.length || (i == 0 && text.isEmpty);
    return Container(
      height: math.max(widget.height, MediaQuery.textScalerOf(context).scale(28) * 1.14 + 20),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.error
              ? w.danger
              : sekarang
                  ? w.brand
                  : w.ctl,
          width: widget.error || sekarang ? 2 : 1,
        ),
      ),
      child: i < text.length
          ? widget.rahasia
              ? Container(width: 12, height: 12, decoration: BoxDecoration(color: w.ink, shape: BoxShape.circle))
              : Tx(text[i], size: 28, weight: w8)
          : sekarang && _focus.hasFocus
              ? Container(width: 2, height: 28, color: w.brand)
              : null,
    );
  }
}

/// Section title with an optional note on the right.
class JudulBagian extends StatelessWidget {
  final String title;
  final Widget? right;

  const JudulBagian(this.title, {super.key, this.right});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: BoxConstraints(minHeight: right == null ? 28 : 48),
        child: Row(children: [Expanded(child: Semantics(header: true, child: Tx(title, size: 20, weight: w7))), ?right]),
      );
}

/// Placeholder rows in the shape of the list that is coming.
class KerangkaMuat extends StatelessWidget {
  final String label;
  const KerangkaMuat(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    Widget bar(double width, double height) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(color: w.line, borderRadius: BorderRadius.circular(4)),
        );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      children: [
        Semantics(liveRegion: true, child: Tx.sub(label)),
        const SizedBox(height: 12),
        for (final n in const [3, 4, 2])
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: w.line))),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(44, 60),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      for (var i = 0; i < n; i++)
                        SizedBox(
                          height: 48,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [bar(const [140.0, 120.0, 168.0, 104.0][i], 16), bar(48, 16)],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// What to say when a list has nothing in it yet.
class Kosong extends StatelessWidget {
  final String title;
  final String message;
  final List<Widget> actions;

  const Kosong(this.title, this.message, {super.key, this.actions = const []});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Tx(title, size: 28, weight: w8),
            const SizedBox(height: 8),
            Tx.sub(message),
            if (actions.isNotEmpty) const SizedBox(height: 24),
            for (final (i, a) in actions.indexed) ...[if (i > 0) const SizedBox(height: 8), a],
          ],
        ),
      );
}

/// Short message at the bottom, with one optional way to take the action back.
void kabarkan(BuildContext context, String text, {String? aksi, VoidCallback? onAksi}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    padding: EdgeInsets.fromLTRB(16, 4, aksi == null ? 16 : 8, 4),
    content: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(child: Text(text)),
          if (aksi != null)
            Tautan(aksi, () {
              m.hideCurrentSnackBar();
              onAksi!();
            }, color: context.w.isDark ? const Color(0xFF0B4A37) : context.w.gold),
        ],
      ),
    ),
    duration: Duration(seconds: aksi == null ? 4 : 7),
  ));
}

Future<T?> buka<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

/// "AF" from "Ust. Ahmad Fauzan"; titles are left out.
String inisial(String? nama) {
  final kata = [
    for (final k in (nama ?? '').split(RegExp(r'\s+')))
      if (k.isNotEmpty && !RegExp(r'^(ust|ustz|ustadz|ustadzah|h|hj|kh|bpk|bapak|ibu|tpq|kak)\.?$', caseSensitive: false).hasMatch(k)) k,
  ];
  return kata.take(2).map((k) => k[0].toUpperCase()).join();
}

/// Takes the drag from the first touch, even inside a scrolling page.
class EagerPanRecognizer extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
