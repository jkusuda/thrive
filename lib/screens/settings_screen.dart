import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/auth_provider.dart';
import '../theme/palette.dart';
import '../theme/text_styles.dart';
import '../widgets/chunky_button.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';

/// Half-sheet hero settings overlay (SettingsV2). Shown via showModalBottomSheet
/// over the dimmed garden. Height ~460px.
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({super.key});

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  bool _reminderOn = true;

  void _showOnboarding() {
    final nav = Navigator.of(context);
    nav.pop();
    nav.push<void>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (ctx) => OnboardingScreen(onComplete: () => Navigator.of(ctx).pop()),
    ));
  }

  void _showLogin() {
    final nav = Navigator.of(context);
    nav.pop();
    nav.push<void>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const LoginScreen(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 472,
      decoration: const BoxDecoration(
        color: Palette.cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(top: BorderSide(color: Palette.inkLine, width: 1.5)),
        boxShadow: [
          BoxShadow(
            color: Color(0x40000000),
            offset: Offset(0, -6),
            blurRadius: 22,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Grabber
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 0),
            child: Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Palette.inkSoft,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Settings', style: AppText.caveat(size: 26)),
                    Text(
                      '${context.watch<AuthProvider>().user?.email ?? 'Guest'} · free',
                      style: AppText.patrickHand(size: 12, color: Palette.ink2),
                    ),
                  ],
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Transform.rotate(
                    angle: 15 * math.pi / 180,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Palette.paperHi,
                        border: Border.all(color: Palette.inkLine, width: 1.5),
                        boxShadow: const [
                          BoxShadow(color: Palette.inkSoft, offset: Offset(0, 2)),
                        ],
                      ),
                      child: Center(
                        child: Text('×', style: AppText.caveat(size: 20, color: Palette.mossDk)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Daily reminder hero card
          _ReminderCard(
            on: _reminderOn,
            onToggle: (v) => setState(() => _reminderOn = v),
          ),

          const SizedBox(height: 14),

          // Pro subscription card
          const _ProCard(),

          const SizedBox(height: 14),

          // Compact link list
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _LinkGrid(
              onShowOnboarding: _showOnboarding,
              onShowLogin: _showLogin,
              onSignOut: () => context.read<AuthProvider>().signOut(),
            ),
          ),

          const Spacer(),

          // Version footer
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Text(
              'v 1.0 (12) · made with leaves and pixels',
              style: AppText.patrickHand(size: 11, color: Palette.inkSoft),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Daily reminder card ──────────────────────────────────────────────────────

class _ReminderCard extends StatelessWidget {
  final bool on;
  final ValueChanged<bool> onToggle;
  const _ReminderCard({required this.on, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Palette.paperHi,
        border: Border.all(color: Palette.inkLine, width: 1.5),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Palette.inkSoft, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          // Lantern glyph
          SizedBox(
            width: 40,
            height: 40,
            child: CustomPaint(painter: _SmallLanternPainter()),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily reminder',
                  style: AppText.caveat(size: 20),
                ),
                const SizedBox(height: 2),
                RichText(
                  text: TextSpan(
                    style: AppText.patrickHand(size: 13, color: Palette.ink2),
                    children: const [
                      TextSpan(text: 'One nudge at '),
                      TextSpan(
                        text: '8:00 PM',
                        style: TextStyle(
                          color: Palette.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextSpan(text: ' · tap to change'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _MossToggle(value: on, onChanged: onToggle),
        ],
      ),
    );
  }
}

// ── Pro subscription card ────────────────────────────────────────────────────

class _ProCard extends StatelessWidget {
  const _ProCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Palette.paperLo, Palette.skyMid],
        ),
        border: Border.all(color: Palette.inkLine, width: 1.5),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Palette.inkSoft, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Palette.clay,
              border: Border.all(color: Palette.inkLine, width: 1.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text('★', style: AppText.caveat(size: 22)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Upgrade to Pro', style: AppText.caveat(size: 20)),
                const SizedBox(height: 2),
                Text(
                  'Bigger plots · cloud sync · \$3/mo',
                  style: AppText.patrickHand(size: 13, color: Palette.ink2),
                ),
              ],
            ),
          ),
          ChunkyButton(
            variant: ButtonVariant.clay,
            size: ButtonSize.sm,
            child: const Text('View'),
          ),
        ],
      ),
    );
  }
}

// ── Compact 2-column link grid ───────────────────────────────────────────────

class _LinkGrid extends StatelessWidget {
  final VoidCallback onShowOnboarding;
  final VoidCallback onShowLogin;
  final VoidCallback onSignOut;
  const _LinkGrid({
    required this.onShowOnboarding,
    required this.onShowLogin,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final normal = AppText.patrickHand(size: 14, color: Palette.ink2);
    final danger = AppText.patrickHand(size: 14, color: const Color(0xFF993C1D));
    final dev = AppText.patrickHand(size: 13, color: Palette.mossDk)
        .copyWith(fontWeight: FontWeight.w700);

    return Column(
      children: [
        // Standard links
        Wrap(
          spacing: 0,
          runSpacing: 2,
          children: [
            _LinkCell('· Sign out', normal, onTap: onSignOut),
            _LinkCell('· Restore purchases', normal),
            _LinkCell('· Privacy policy', normal),
            _LinkCell('· Terms', normal),
            _LinkCell('· Get help', normal),
            _LinkCell('· Delete account', danger),
          ],
        ),
        const SizedBox(height: 8),
        // Dev affordance
        Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: Palette.inkSoft.withValues(alpha: 0.3), width: 1),
            ),
          ),
          child: Row(
            children: [
              Text('Dev: ', style: AppText.patrickHand(size: 12, color: Palette.inkSoft)),
              GestureDetector(
                onTap: onShowOnboarding,
                child: Text('Show Onboarding', style: dev),
              ),
              Text(
                '  ·  ',
                style: AppText.patrickHand(size: 12, color: Palette.inkSoft),
              ),
              GestureDetector(
                onTap: onShowLogin,
                child: Text('Show Login', style: dev),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LinkCell extends StatelessWidget {
  final String text;
  final TextStyle style;
  final VoidCallback? onTap;
  const _LinkCell(this.text, this.style, {this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 160,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Text(text, style: style),
        ),
      ),
    );
  }
}

// ── Moss toggle ──────────────────────────────────────────────────────────────

class _MossToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const _MossToggle({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 52,
        height: 30,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: value ? Palette.moss : Palette.inkBone,
          border: Border.all(
            color: value ? Palette.mossDk : Palette.inkSoft,
            width: 1.5,
          ),
          boxShadow: value
              ? const [BoxShadow(color: Palette.mossDk, offset: Offset(0, 2))]
              : null,
        ),
        child: Stack(
          children: [
            AnimatedPositioned(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              left: value ? 24 : 2,
              top: 2,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Palette.paperHi,
                  border: Border.all(
                    color: value ? Palette.mossDk : Palette.inkSoft,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Small 40×40 lantern for the reminder card — inline to avoid a second file
class _SmallLanternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 40.0;

    canvas.drawOval(
      Rect.fromCenter(center: Offset(20 * s, 37 * s), width: 26 * s, height: 4 * s),
      Paint()..color = Palette.inkLine.withValues(alpha: 0.15),
    );
    canvas.drawRect(
      Rect.fromLTWH(18 * s, 14 * s, 4 * s, 20 * s),
      Paint()..color = Palette.soilLo,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(20 * s, 15 * s), width: 14 * s, height: 12 * s),
      Paint()..color = Palette.lantern,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(20 * s, 15 * s), width: 14 * s, height: 12 * s),
      Paint()
        ..color = Palette.inkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawLine(
      Offset(13 * s, 13 * s),
      Offset(27 * s, 13 * s),
      Paint()
        ..color = Palette.inkLine
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(
      Offset(20 * s, 15 * s),
      3 * s,
      Paint()..color = Palette.sun,
    );
  }

  @override
  bool shouldRepaint(covariant _SmallLanternPainter old) => false;
}
