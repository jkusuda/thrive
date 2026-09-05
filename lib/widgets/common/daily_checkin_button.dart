import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/profile_provider.dart';
import '../../services/profile_service.dart';
import '../../theme/palette.dart';
import '../../theme/text_styles.dart';

/// Three-phase claim button for the daily check-in card:
///
///   ready    → green CLAIM pill, tappable
///   awarded  → cream "+N" pill shown briefly after a successful claim
///   cooldown → muted pill counting down HH:MM:SS to the next claim window
///
/// Phase selection on build comes from [ProfileProvider]; the awarded phase is
/// a local transient triggered by [_handleTap] so the user sees the reward
/// before the cooldown timer takes over.
class DailyCheckinButton extends StatefulWidget {
  const DailyCheckinButton({super.key});

  @override
  State<DailyCheckinButton> createState() => _DailyCheckinButtonState();
}

enum _Phase { ready, awarded, cooldown }

class _DailyCheckinButtonState extends State<DailyCheckinButton> {
  static const _awardedHoldDuration = Duration(milliseconds: 1400);

  int? _awardedAmount;
  Timer? _awardedTimer;
  Timer? _cooldownTicker;
  bool _claiming = false;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _syncCooldown();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncCooldown();
  }

  @override
  void dispose() {
    _awardedTimer?.cancel();
    _cooldownTicker?.cancel();
    super.dispose();
  }

  void _syncCooldown() {
    final next = context.read<ProfileProvider>().nextClaimAt;
    if (next == null) {
      _cooldownTicker?.cancel();
      _cooldownTicker = null;
      return;
    }
    _remaining = next.difference(DateTime.now().toUtc());
    _cooldownTicker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final n = context.read<ProfileProvider>().nextClaimAt;
      if (n == null) {
        setState(() => _remaining = Duration.zero);
        _cooldownTicker?.cancel();
        _cooldownTicker = null;
        return;
      }
      setState(() => _remaining = n.difference(DateTime.now().toUtc()));
    });
  }

  Future<void> _handleTap() async {
    if (_claiming) return;
    final provider = context.read<ProfileProvider>();
    setState(() => _claiming = true);
    try {
      final result = await provider.claimDailyCheckin();
      if (!mounted) return;
      setState(() {
        _awardedAmount = result.seedsAwarded;
        _claiming = false;
      });
      _awardedTimer?.cancel();
      _awardedTimer = Timer(_awardedHoldDuration, () {
        if (!mounted) return;
        setState(() => _awardedAmount = null);
        _syncCooldown();
      });
    } on AlreadyClaimedException catch (_) {
      // Server says we're out of sync — refresh and the cooldown phase will
      // render on the next build.
      await provider.refresh();
      if (!mounted) return;
      setState(() => _claiming = false);
      _syncCooldown();
    } catch (_) {
      if (!mounted) return;
      setState(() => _claiming = false);
    }
  }

  _Phase _phase(ProfileProvider profile) {
    if (_awardedAmount != null) return _Phase.awarded;
    if (profile.hasClaimedToday) return _Phase.cooldown;
    return _Phase.ready;
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>();
    final phase = _phase(profile);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1).animate(anim),
          child: child,
        ),
      ),
      child: switch (phase) {
        _Phase.ready => _ClaimPill(
            key: const ValueKey('ready'),
            label: 'CLAIM',
            onTap: _claiming ? null : _handleTap,
          ),
        _Phase.awarded => _AwardedPill(
            key: const ValueKey('awarded'),
            amount: _awardedAmount ?? 0,
          ),
        _Phase.cooldown => _CooldownPill(
            key: const ValueKey('cooldown'),
            remaining: _remaining,
          ),
      },
    );
  }
}

class _ClaimPill extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _ClaimPill({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Opacity(
        opacity: disabled ? 0.6 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Palette.moss,
            border: Border.all(color: Palette.mossDk, width: 1.5),
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(color: Color(0x2E000000), offset: Offset(0, 2)),
            ],
          ),
          child: Text(
            label,
            style: AppText.nunito(
              size: 12,
              weight: FontWeight.w800,
              color: Palette.paperHi,
            ).copyWith(letterSpacing: 0.6),
          ),
        ),
      ),
    );
  }
}

class _AwardedPill extends StatelessWidget {
  final int amount;
  const _AwardedPill({super.key, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Palette.leafChip,
        border: Border.all(color: Palette.mossDk, width: 1.5),
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(color: Color(0x2E000000), offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/seed_icon.png',
            width: 14,
            height: 14,
            filterQuality: FilterQuality.none,
          ),
          const SizedBox(width: 4),
          Text(
            '+$amount',
            style: AppText.nunito(
              size: 12,
              weight: FontWeight.w800,
              color: Palette.mossDk,
            ).copyWith(letterSpacing: 0.4),
          ),
        ],
      ),
    );
  }
}

class _CooldownPill extends StatelessWidget {
  final Duration remaining;
  const _CooldownPill({super.key, required this.remaining});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Palette.paperLo,
        border: Border.all(color: Palette.inkLine, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        _formatRemaining(remaining),
        style: AppText.nunito(
          size: 12,
          weight: FontWeight.w800,
          color: Palette.ink2,
        ).copyWith(letterSpacing: 0.6, fontFeatures: const [
          FontFeature.tabularFigures(),
        ]),
      ),
    );
  }
}

String _formatRemaining(Duration d) {
  if (d.isNegative || d == Duration.zero) return '00:00:00';
  final h = d.inHours.toString().padLeft(2, '0');
  final m = (d.inMinutes % 60).toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '$h:$m:$s';
}
