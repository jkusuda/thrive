import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/auth_provider.dart';
import '../theme/palette.dart';
import '../theme/text_styles.dart';
import '../widgets/apple_sign_in_button.dart';
import '../widgets/seed_pill.dart';
import '../widgets/google_sign_in_button.dart';
import '../widgets/iso_chunk.dart';
import '../widgets/plant.dart';
import '../widgets/seed_accent.dart';

const _kLoginPlants = <PlacedPlant>[
  PlacedPlant(i: 1, j: 1, kind: PlantKind.tree),
  PlacedPlant(i: 2, j: 3, kind: PlantKind.flower, tone: Palette.clayBlush),
  PlacedPlant(i: 3, j: 0, kind: PlantKind.bush),
  PlacedPlant(i: 0, j: 2, kind: PlantKind.sprout),
  PlacedPlant(i: 3, j: 3, kind: PlantKind.flower, tone: Palette.petalYellow),
];

/// "Wake up your garden" — returning-user login screen shown when the user had
/// previously signed in but their Supabase session has expired.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  Future<void> _startFresh(BuildContext context) async {
    await context.read<AuthProvider>().startFresh();
    // AuthGate reacts to hasSignedIn=false and routes to OnboardingScreen.
    // If pushed as a route (dev affordance), also pop.
    if (context.mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final isSigningIn = context.watch<AuthProvider>().isSigningIn;

    return Scaffold(
      backgroundColor: Palette.cream,
      body: Stack(
        children: [
          // ── Sapling dialogue at top ────────────────────────────────────────
          Positioned(
            top: 80,
            left: 0,
            right: 0,
            child: Center(
              child: _SaplingDialogue(),
            ),
          ),

          // ── Locked garden vignette card ───────────────────────────────────
          Positioned(
            top: 156,
            left: 24,
            right: 24,
            child: _LockedGardenCard(),
          ),

          // ── Sign-in buttons ───────────────────────────────────────────────
          Positioned(
            top: 470,
            left: 24,
            right: 24,
            child: isSigningIn
                ? const Center(child: CircularProgressIndicator(color: Palette.moss))
                : Column(
                    children: [
                      AppleSignInButton(
                        label: 'Wake up your garden',
                      ), // iOS only — not functional yet
                      const SizedBox(height: 12),
                      GoogleSignInButton(
                        label: 'Continue with Google',
                        onTap: () => context.read<AuthProvider>().signInWithGoogle(),
                      ),
                    ],
                  ),
          ),

          // ── Secondary links ───────────────────────────────────────────────
          Positioned(
            top: 612,
            left: 24,
            right: 24,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: isSigningIn ? null : () => _startFresh(context),
                  child: Text(
                    'Start fresh',
                    style: AppText.patrickHand(
                      size: 14,
                      color: isSigningIn ? Palette.inkSoft : Palette.ink2,
                    ).copyWith(
                      decoration: TextDecoration.underline,
                      decorationStyle: TextDecorationStyle.dashed,
                      decorationColor: isSigningIn ? Palette.inkSoft : Palette.ink2,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('·', style: AppText.patrickHand(size: 14, color: Palette.inkSoft)),
                ),
                Text('Get help', style: AppText.patrickHand(size: 14, color: Palette.ink2)),
              ],
            ),
          ),

          // ── Privacy footer ────────────────────────────────────────────────
          Positioned(
            bottom: 80,
            left: 24,
            right: 24,
            child: Text(
              'Privacy · Terms · Restore purchases',
              style: AppText.patrickHand(size: 12, color: Palette.inkSoft),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

// Dialogue bubble with seed icon — "Hey — let's unlock your garden!"
class _SaplingDialogue extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.paperHi,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Palette.inkLine, width: 1.5),
        boxShadow: [
          const BoxShadow(color: Palette.inkSoft, offset: Offset(0, 3)),
          BoxShadow(
            color: const Color(0xFF2E2A20).withValues(alpha: 0.12),
            offset: const Offset(0, 6),
            blurRadius: 16,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SeedAccent(size: 18),
          const SizedBox(width: 8),
          Text(
            'Hey — let\'s unlock your garden!',
            style: AppText.patrickHand(size: 15, color: Palette.ink),
          ),
        ],
      ),
    );
  }
}

// Locked garden card: blurred, desaturated garden vignette + lock badge + caption
class _LockedGardenCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Palette.paperHi,
        border: Border.all(color: Palette.inkLine, width: 1.5),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Palette.inkSoft, offset: Offset(0, 3)),
          BoxShadow(
            color: Color(0x1A2E2A20),
            offset: Offset(0, 6),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Vignette
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 210,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Palette.skyTop, Palette.skyMid],
                ),
              ),
              child: Stack(
                children: [
                  // Blurred garden
                  Positioned.fill(
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                      child: ColorFiltered(
                        colorFilter: ColorFilter.matrix([
                          0.6, 0.2, 0.1, 0, 0,
                          0.1, 0.6, 0.1, 0, 0,
                          0.1, 0.1, 0.6, 0, 0,
                          0,   0,   0,   1, 0,
                        ]),
                        child: const IsoChunk(
                          width: 280,
                          height: 210,
                          plants: _kLoginPlants,
                          showPath: false,
                        ),
                      ),
                    ),
                  ),
                  // Dim overlay
                  Positioned.fill(
                    child: Container(
                      color: const Color(0xFF2E2A20).withValues(alpha: 0.18),
                    ),
                  ),
                  // Lock badge
                  Center(
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Palette.paperHi,
                        border: Border.all(color: Palette.inkLine, width: 1.5),
                        boxShadow: const [
                          BoxShadow(color: Palette.inkSoft, offset: Offset(0, 3)),
                          BoxShadow(
                            color: Color(0x1A2E2A20),
                            offset: Offset(0, 5),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: Center(
                        child: SizedBox(
                          width: 26,
                          height: 26,
                          child: CustomPaint(painter: _LockPainter()),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Caption row
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Sleeping since Tuesday · 11 plants',
                  style: AppText.patrickHand(size: 13, color: Palette.ink2),
                ),
                Row(
                  children: [
                    const SeedGlyph(size: 12),
                    const SizedBox(width: 4),
                    Text(
                      '248',
                      style: AppText.nunito(size: 13, color: Palette.ink),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Padlock icon — SVG-equivalent: body rect + U-shackle + keyhole dot.
class _LockPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 26.0;

    final bodyFill = Paint()..color = Palette.clay;
    final stroke = Paint()
      ..color = Palette.inkLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Body
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(6 * s, 11 * s, 14 * s, 11 * s),
      const Radius.circular(2),
    );
    canvas.drawRRect(body, bodyFill);
    canvas.drawRRect(body, stroke);

    // Shackle (U path)
    final shackle = Path()
      ..moveTo(8.5 * s, 11 * s)
      ..lineTo(8.5 * s, 7.5 * s)
      ..arcToPoint(
        Offset(17.5 * s, 7.5 * s),
        radius: Radius.circular(4.5 * s),
        clockwise: false,
      )
      ..lineTo(17.5 * s, 11 * s);
    canvas.drawPath(shackle, stroke..style = PaintingStyle.stroke);

    // Keyhole dot
    canvas.drawCircle(
      Offset(13 * s, 16 * s),
      1.5 * s,
      Paint()..color = Palette.inkLine,
    );
  }

  @override
  bool shouldRepaint(covariant _LockPainter old) => false;
}
