import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/auth_provider.dart';
import '../theme/palette.dart';
import '../theme/text_styles.dart';
import '../widgets/apple_sign_in_button.dart';
import '../widgets/chunky_button.dart';
import '../widgets/google_sign_in_button.dart';
import '../widgets/iso_chunk.dart';
import '../widgets/leaf_accent.dart';
import '../widgets/plant.dart';
import '../widgets/sky_scene.dart';
import '../widgets/step_dots.dart';

const _kOnbPlants = <PlacedPlant>[
  PlacedPlant(i: 1, j: 1, kind: PlantKind.tree),
  PlacedPlant(i: 2, j: 3, kind: PlantKind.flower, tone: Palette.clayBlush),
  PlacedPlant(i: 3, j: 0, kind: PlantKind.bush),
  PlacedPlant(i: 0, j: 2, kind: PlantKind.sprout),
];

/// Full-screen 3-step onboarding flow (Welcome → Notification time → Apple Sign-in).
/// [onComplete] is an optional callback invoked after onboarding finishes —
/// used when this screen is pushed as a route (e.g. dev affordance). When null
/// the AuthGate handles routing automatically via AuthProvider state changes.
class OnboardingScreen extends StatefulWidget {
  final VoidCallback? onComplete;
  const OnboardingScreen({super.key, this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _ctrl = PageController();
  int _page = 0;

  void _next() {
    if (_page < 2) {
      _ctrl.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _back() {
    if (_page > 0) {
      _ctrl.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _signInWithGoogle() async {
    await context.read<AuthProvider>().signInWithGoogle();
    widget.onComplete?.call();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSigningIn = context.watch<AuthProvider>().isSigningIn;

    return Scaffold(
      body: PageView(
        controller: _ctrl,
        physics: const NeverScrollableScrollPhysics(),
        onPageChanged: (p) => setState(() => _page = p),
        children: [
          _WelcomePage(onContinue: _next),
          _NotifPage(onContinue: _next, onBack: _back),
          _SignInPage(
            onGoogleSignIn: _signInWithGoogle,
            onBack: _back,
            isSigningIn: isSigningIn,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────
// Page 1 — Welcome
// ─────────────────────────────────
class _WelcomePage extends StatelessWidget {
  final VoidCallback onContinue;
  const _WelcomePage({required this.onContinue});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const SkyScene(),

        // Garden
        const Positioned(
          top: 110,
          left: 0,
          right: 0,
          child: Center(
            child: IsoChunk(
              width: 340,
              height: 290,
              plants: _kOnbPlants,
              showPath: false,
            ),
          ),
        ),

        // Headline + sub
        Positioned(
          top: 410,
          left: 24,
          right: 24,
          child: Column(
            children: [
              Text(
                'Grow a garden from\nwhat you\'re grateful for',
                style: AppText.caveat(size: 32, weight: FontWeight.w700, height: 1.05),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'A specific thought a day becomes\na small world over time.',
                style: AppText.patrickHand(size: 16, height: 1.35),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),

        // Continue + dots
        Positioned(
          bottom: 64,
          left: 24,
          right: 24,
          child: Column(
            children: [
              ChunkyButton(
                variant: ButtonVariant.moss,
                size: ButtonSize.lg,
                onTap: onContinue,
                child: const Center(child: Text('Continue')),
              ),
              const SizedBox(height: 18),
              const StepDots(step: 0),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────
// Page 2 — Notification time
// ─────────────────────────────────
class _NotifPage extends StatelessWidget {
  final VoidCallback onContinue;
  final VoidCallback onBack;
  const _NotifPage({required this.onContinue, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Palette.cream,
      child: Stack(
        children: [
          // Back chevron
          Positioned(
            top: 60,
            left: 18,
            child: GestureDetector(
              onTap: onBack,
              child: Text(
                '‹',
                style: AppText.caveat(size: 34, weight: FontWeight.w700, color: Palette.mossDk),
              ),
            ),
          ),

          // Lantern motif
          const Positioned(
            top: 96,
            left: 0,
            right: 0,
            child: Center(child: _LanternMotif()),
          ),

          // Headline
          Positioned(
            top: 174,
            left: 24,
            right: 24,
            child: Column(
              children: [
                Text(
                  'When should we\nremind you?',
                  style: AppText.caveat(size: 30, weight: FontWeight.w700, height: 1.05),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  'One nudge a day. You can change this later.',
                  style: AppText.patrickHand(size: 15, height: 1.35),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          // Time picker card
          const Positioned(
            top: 304,
            left: 32,
            right: 32,
            child: _TimePicker(),
          ),

          // iOS permission note
          Positioned(
            top: 472,
            left: 24,
            right: 24,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                LeafAccent(size: 16, rotateDeg: -10),
                const SizedBox(width: 10),
                Text(
                  'iOS will ask for notification permission next',
                  style: AppText.patrickHand(size: 13, color: Palette.ink2),
                ),
              ],
            ),
          ),

          // Continue + dots
          Positioned(
            bottom: 64,
            left: 24,
            right: 24,
            child: Column(
              children: [
                ChunkyButton(
                  variant: ButtonVariant.moss,
                  size: ButtonSize.lg,
                  onTap: onContinue,
                  child: const Center(child: Text('Continue')),
                ),
                const SizedBox(height: 18),
                const StepDots(step: 1),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────
// Page 3 — Apple Sign-in
// ─────────────────────────────────
class _SignInPage extends StatelessWidget {
  final VoidCallback onGoogleSignIn;
  final VoidCallback onBack;
  final bool isSigningIn;
  const _SignInPage({
    required this.onGoogleSignIn,
    required this.onBack,
    required this.isSigningIn,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Palette.cream,
      child: Stack(
        children: [
          // Back chevron
          Positioned(
            top: 60,
            left: 18,
            child: GestureDetector(
              onTap: onBack,
              child: Text(
                '‹',
                style: AppText.caveat(size: 34, weight: FontWeight.w700, color: Palette.mossDk),
              ),
            ),
          ),

          // Cloud garden illustration
          const Positioned(
            top: 100,
            left: 0,
            right: 0,
            child: Center(
              child: SizedBox(
                width: 170,
                height: 170,
                child: CustomPaint(painter: _CloudGardenPainter()),
              ),
            ),
          ),

          // Headline
          Positioned(
            top: 296,
            left: 24,
            right: 24,
            child: Column(
              children: [
                Text(
                  'Save your garden',
                  style: AppText.caveat(size: 32, weight: FontWeight.w700, height: 1.05),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  'So you don\'t lose what you grow.',
                  style: AppText.patrickHand(size: 16, height: 1.35),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          // Sign-in buttons
          Positioned(
            top: 390,
            left: 24,
            right: 24,
            child: isSigningIn
                ? const Center(child: CircularProgressIndicator(color: Palette.moss))
                : Column(
                    children: [
                      AppleSignInButton(), // iOS only — not functional yet
                      const SizedBox(height: 12),
                      GoogleSignInButton(onTap: onGoogleSignIn),
                    ],
                  ),
          ),

          // Privacy footer
          Positioned(
            bottom: 124,
            left: 24,
            right: 24,
            child: Text(
              'We only store your entries and what you grow.\nPrivacy · Terms',
              style: AppText.patrickHand(size: 12, color: Palette.inkSoft, height: 1.4),
              textAlign: TextAlign.center,
            ),
          ),

          // Dots
          const Positioned(
            bottom: 64,
            left: 0,
            right: 0,
            child: Center(child: StepDots(step: 2)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────
// Supporting widgets
// ─────────────────────────────────

class _LanternMotif extends StatelessWidget {
  const _LanternMotif();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 60,
      height: 60,
      child: CustomPaint(painter: _LanternPainter()),
    );
  }
}

class _LanternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 60.0;

    // Ground shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(30 * s, 56 * s), width: 40 * s, height: 6 * s),
      Paint()..color = Palette.inkLine.withValues(alpha: 0.15),
    );

    // Pole
    canvas.drawRect(
      Rect.fromLTWH(28 * s, 22 * s, 4 * s, 30 * s),
      Paint()..color = Palette.soilLo,
    );
    canvas.drawRect(
      Rect.fromLTWH(28 * s, 22 * s, 4 * s, 30 * s),
      Paint()
        ..color = Palette.inkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Lantern body
    canvas.drawOval(
      Rect.fromCenter(center: Offset(30 * s, 24 * s), width: 20 * s, height: 18 * s),
      Paint()..color = Palette.lantern,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(30 * s, 24 * s), width: 20 * s, height: 18 * s),
      Paint()
        ..color = Palette.inkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Cap line
    canvas.drawLine(
      Offset(20 * s, 20 * s),
      Offset(40 * s, 20 * s),
      Paint()
        ..color = Palette.inkLine
        ..strokeWidth = 1.4,
    );

    // Inner glow
    canvas.drawCircle(Offset(30 * s, 24 * s), 4 * s, Paint()..color = Palette.sun);

    // Sparkle dots
    canvas.drawCircle(
      Offset(14 * s, 14 * s),
      1.5,
      Paint()..color = Palette.petalYellow.withValues(alpha: 0.7),
    );
    canvas.drawCircle(
      Offset(48 * s, 10 * s),
      1.2,
      Paint()..color = Palette.petalYellow.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(covariant _LanternPainter old) => false;
}

class _TimePicker extends StatelessWidget {
  const _TimePicker();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: Palette.paperHi,
        border: Border.all(color: Palette.inkLine, width: 1.5),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Palette.inkSoft, offset: Offset(0, 3)),
          BoxShadow(
            color: Color(0x1A2E2A20),
            offset: Offset(0, 6),
            blurRadius: 14,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _WheelColumn(values: const ['7', '8', '9'], selected: 1),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(':', style: AppText.nunito(size: 36, color: Palette.ink)),
              ),
              _WheelColumn(values: const ['45', '00', '15'], selected: 1),
              const SizedBox(width: 14),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Palette.inkSoft, width: 1.5),
                    ),
                    child: Text('AM', style: AppText.nunito(size: 13, color: Palette.inkSoft)),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Palette.leafChip,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Palette.mossDk, width: 1.5),
                    ),
                    child: Text(
                      'PM',
                      style: AppText.nunito(
                        size: 13,
                        color: Palette.mossDk,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          // Dashed selection band (solid with low opacity to approximate dashes)
          IgnorePointer(
            child: Align(
              alignment: Alignment.center,
              child: FractionallySizedBox(
                widthFactor: 0.62,
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Palette.mossDk.withValues(alpha: 0.45),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WheelColumn extends StatelessWidget {
  final List<String> values;
  final int selected;
  const _WheelColumn({required this.values, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(values.length, (i) {
        final active = i == selected;
        return Text(
          values[i],
          style: AppText.nunito(
            size: active ? 38 : 18,
            color: active ? Palette.ink : Palette.inkSoft,
            height: 1.1,
          ),
        );
      }),
    );
  }
}

// Cloud-garden illustration for page 3 — three overlapping cloud ellipses
// with a tiny isometric garden plot, sparkles (✦) rendered as cross shapes.
class _CloudGardenPainter extends CustomPainter {
  const _CloudGardenPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 170.0;

    final cloudFill = Paint()..color = Palette.paperHi.withValues(alpha: 0.85);
    final cloudStroke = Paint()
      ..color = Palette.inkLine.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * s;

    // Three cloud ellipses
    final clouds = [
      Rect.fromCenter(center: Offset(40 * s, 90 * s), width: 64 * s, height: 44 * s),
      Rect.fromCenter(center: Offset(130 * s, 90 * s), width: 64 * s, height: 44 * s),
      Rect.fromCenter(center: Offset(85 * s, 74 * s), width: 96 * s, height: 68 * s),
    ];
    for (final r in clouds) {
      canvas.drawOval(r, cloudFill);
      canvas.drawOval(r, cloudStroke);
    }
    // Seam eraser — solid white, no stroke
    canvas.drawOval(
      Rect.fromCenter(center: Offset(85 * s, 80 * s), width: 120 * s, height: 52 * s),
      Paint()..color = Palette.paperHi,
    );

    // ── tiny garden, origin translated to (85, 60) ──────────────────────────
    final gx = 85 * s;
    final gy = 60 * s;

    // Grass diamond
    final diamond = Path()
      ..moveTo(gx - 30 * s, gy + 12 * s)
      ..lineTo(gx, gy - 3 * s)
      ..lineTo(gx + 30 * s, gy + 12 * s)
      ..lineTo(gx, gy + 27 * s)
      ..close();
    canvas.drawPath(diamond, Paint()..color = Palette.leafLt);
    canvas.drawPath(
      diamond,
      Paint()
        ..color = Palette.inkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * s,
    );

    // Tree trunk
    canvas.drawRect(
      Rect.fromLTWH(gx - 2 * s, gy + 6 * s, 4 * s, 10 * s),
      Paint()..color = Palette.soil,
    );
    // Tree foliage
    canvas.drawOval(
      Rect.fromCenter(center: Offset(gx, gy), width: 20 * s, height: 18 * s),
      Paint()..color = Palette.moss,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(gx, gy), width: 20 * s, height: 18 * s),
      Paint()
        ..color = Palette.inkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 * s,
    );

    // Flower
    final stemPaint = Paint()
      ..color = Palette.mossDk
      ..strokeWidth = 1.2 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(gx - 14 * s, gy + 20 * s),
      Offset(gx - 14 * s, gy + 10 * s),
      stemPaint,
    );
    canvas.drawCircle(Offset(gx - 14 * s, gy + 7 * s), 3 * s, Paint()..color = Palette.clayBlush);
    canvas.drawCircle(
      Offset(gx - 14 * s, gy + 7 * s),
      3 * s,
      Paint()
        ..color = Palette.inkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8 * s,
    );

    // Sprout
    canvas.drawLine(
      Offset(gx + 12 * s, gy + 22 * s),
      Offset(gx + 12 * s, gy + 14 * s),
      stemPaint,
    );
    final sproutLeafFill = Paint()..color = Palette.leafLt;
    final sproutLeafStroke = Paint()
      ..color = Palette.inkLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7 * s;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(gx + 9 * s, gy + 13 * s), width: 6 * s, height: 4 * s),
      sproutLeafFill,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(gx + 9 * s, gy + 13 * s), width: 6 * s, height: 4 * s),
      sproutLeafStroke,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(gx + 15 * s, gy + 11 * s), width: 6 * s, height: 4 * s),
      sproutLeafFill,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(gx + 15 * s, gy + 11 * s), width: 6 * s, height: 4 * s),
      sproutLeafStroke,
    );

    // Sparkles (✦ approximated as 4-line star)
    final sparklePaint = Paint()
      ..color = Palette.petalYellow
      ..strokeWidth = 1.5 * s
      ..strokeCap = StrokeCap.round;
    _sparkle(canvas, 32 * s, 48 * s, 7 * s, sparklePaint);
    _sparkle(canvas, 130 * s, 58 * s, 5 * s, sparklePaint);
  }

  void _sparkle(Canvas canvas, double cx, double cy, double r, Paint p) {
    canvas.drawLine(Offset(cx, cy - r), Offset(cx, cy + r), p);
    canvas.drawLine(Offset(cx - r, cy), Offset(cx + r, cy), p);
    final d = r * math.cos(math.pi / 4);
    canvas.drawLine(Offset(cx - d, cy - d), Offset(cx + d, cy + d), p);
    canvas.drawLine(Offset(cx - d, cy + d), Offset(cx + d, cy - d), p);
  }

  @override
  bool shouldRepaint(covariant _CloudGardenPainter old) => false;
}

