import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/tpq_tokens.dart';
import '../widgets/account_privacy_sheet.dart';
import '../widgets/qaluna_widgets.dart';

/// First page of the app: logo, greeting and sign-in, centred on the screen.
class WelcomeView extends StatelessWidget {
  final ScrollController controller;
  final bool busy;
  final String? errorMessage;
  final VoidCallback onGoogle;
  final VoidCallback onEmail;

  const WelcomeView({
    super.key,
    required this.controller,
    required this.busy,
    required this.errorMessage,
    required this.onGoogle,
    required this.onEmail,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: TPQTokens.brandEmeraldDark,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              controller: controller,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight, minWidth: box.maxWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SizedBox.shrink(),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(28),
                                child: Image.asset('assets/qaluna_playstore_icon_512.png', width: 112, height: 112),
                              ),
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Selamat datang\ndi QALUNA',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white, fontSize: 40, height: 1.1, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Buku mengaji TPQ di HP-mu',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: TPQTokens.textOnHeaderSub, fontSize: 16),
                            ),
                            const SizedBox(height: 36),
                            if (errorMessage != null) ...[
                              Tx(errorMessage!, weight: w6, color: Colors.white, align: TextAlign.center),
                              const SizedBox(height: 16),
                            ],
                            _googleButton(),
                            const SizedBox(height: 8),
                            TextButton(
                              style: TextButton.styleFrom(foregroundColor: Colors.white),
                              onPressed: busy ? null : onEmail,
                              child: const Text('Masuk dengan email'),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: TPQTokens.textOnHeaderSub),
                        onPressed: () => showAccountPrivacySheet(context),
                        child: const Text('Kebijakan privasi'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _googleButton() => ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: TPQTokens.textDark,
          disabledBackgroundColor: Colors.white,
          disabledForegroundColor: TPQTokens.textMuted,
          minimumSize: const Size.fromHeight(56),
        ),
        onPressed: busy ? null : onGoogle,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox.square(
              dimension: 22,
              child: busy
                  ? const CircularProgressIndicator(strokeWidth: 2.5)
                  : const CustomPaint(painter: _GoogleLogoPainter()),
            ),
            const SizedBox(width: 12),
            Flexible(child: Text(busy ? 'Sedang masuk...' : 'Masuk dengan Google')),
          ],
        ),
      );
}

/// The four-colour Google "G", drawn on a 48 x 48 grid.
class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 48);
    void fill(int color, Path path) => canvas.drawPath(path..close(), Paint()..color = Color(color));

    fill(
      0xFFEA4335,
      Path()
        ..moveTo(24, 9.5)
        ..relativeCubicTo(3.54, 0, 6.71, 1.22, 9.21, 3.6)
        ..relativeLineTo(6.85, -6.85)
        ..cubicTo(35.9, 2.38, 30.47, 0, 24, 0)
        ..cubicTo(14.62, 0, 6.51, 5.38, 2.56, 13.22)
        ..relativeLineTo(7.98, 6.19)
        ..cubicTo(12.43, 13.72, 17.74, 9.5, 24, 9.5),
    );
    fill(
      0xFF4285F4,
      Path()
        ..moveTo(46.98, 24.55)
        ..relativeCubicTo(0, -1.57, -0.15, -3.09, -0.38, -4.55)
        ..lineTo(24, 20)
        ..relativeLineTo(0, 9.02)
        ..relativeLineTo(12.94, 0)
        ..relativeCubicTo(-0.58, 2.96, -2.26, 5.48, -4.78, 7.18)
        ..relativeLineTo(7.73, 6)
        ..relativeCubicTo(4.51, -4.18, 7.09, -10.36, 7.09, -17.65),
    );
    fill(
      0xFFFBBC05,
      Path()
        ..moveTo(10.53, 28.59)
        ..relativeCubicTo(-0.48, -1.45, -0.76, -2.99, -0.76, -4.59)
        ..relativeCubicTo(0, -1.6, 0.27, -3.14, 0.76, -4.59)
        ..relativeLineTo(-7.98, -6.19)
        ..cubicTo(0.92, 16.46, 0, 20.12, 0, 24)
        ..relativeCubicTo(0, 3.88, 0.92, 7.54, 2.56, 10.78)
        ..relativeLineTo(7.97, -6.19),
    );
    fill(
      0xFF34A853,
      Path()
        ..moveTo(24, 48)
        ..relativeCubicTo(6.48, 0, 11.93, -2.13, 15.89, -5.81)
        ..relativeLineTo(-7.73, -6)
        ..relativeCubicTo(-2.15, 1.45, -4.92, 2.3, -8.16, 2.3)
        ..relativeCubicTo(-6.26, 0, -11.57, -4.22, -13.47, -9.91)
        ..relativeLineTo(-7.98, 6.19)
        ..cubicTo(6.51, 42.62, 14.62, 48, 24, 48),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
