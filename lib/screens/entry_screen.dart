import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/entries_provider.dart';
import '../theme/palette.dart';
import '../theme/text_styles.dart';
import '../widgets/chunky_button.dart';
import '../widgets/iso_chunk.dart';
import '../widgets/leaf_accent.dart';
import '../widgets/plant.dart';
import '../widgets/seed_accent.dart';
import '../widgets/sky_scene.dart';

class EntryScreen extends StatelessWidget {
  const EntryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Stack(
        children: [
          Positioned.fill(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: const Stack(
                children: [
                  SkyScene(),
                  Positioned(
                    top: 130,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: IsoChunk(
                        width: 380,
                        height: 340,
                        plants: [
                          PlacedPlant(i: 1, j: 1, kind: PlantKind.tree),
                          PlacedPlant(
                              i: 2,
                              j: 3,
                              kind: PlantKind.flower,
                              tone: Palette.petalBlush),
                          PlacedPlant(i: 3, j: 0, kind: PlantKind.bush),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              color: Palette.scrimHeavy,
            ),
          ),
          const Positioned(
            top: 76,
            bottom: 36,
            left: 16,
            right: 16,
            child: _NotebookCard(),
          ),
        ],
      ),
    );
  }
}

class _NotebookCard extends StatefulWidget {
  const _NotebookCard();

  @override
  State<_NotebookCard> createState() => _NotebookCardState();
}

class _NotebookCardState extends State<_NotebookCard> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  Future<void> _submit() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final provider = context.read<EntriesProvider>();
    try {
      final entry = await provider.submit(_controller.text);
      if (entry != null) navigator.maybePop();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text("Couldn't save entry: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final submitting = context.watch<EntriesProvider>().isSubmitting;
    final canSubmit = !submitting && _controller.text.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.paperHi, Palette.cream],
        ),
        border: Border.all(color: Palette.inkLine, width: 1.5),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          const BoxShadow(color: Palette.inkSoft, offset: Offset(0, 8)),
          BoxShadow(
            color: const Color(0xFF2E2A20).withValues(alpha: 0.35),
            offset: const Offset(0, 14),
            blurRadius: 36,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          const _SpiralStrip(),
          const _NotebookHeader(),
          Expanded(child: _LinedArea(controller: _controller)),
          _NotebookFooter(canSubmit: canSubmit, onSubmit: _submit),
        ],
      ),
    );
  }
}

class _SpiralStrip extends StatelessWidget {
  const _SpiralStrip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF4ECD8), Palette.paperEdge],
        ),
        border: Border(
          bottom: BorderSide(color: Palette.inkLine, width: 1.5),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(14, (i) {
          return Container(
            width: 9,
            height: 16,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Palette.paperHi, Palette.inkBone],
              ),
              border: Border.all(color: Palette.inkLine, width: 1.2),
            ),
          );
        }),
      ),
    );
  }
}

class _NotebookHeader extends StatelessWidget {
  const _NotebookHeader();

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('EEE · MMM d').format(DateTime.now());
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Palette.inkSoft.withValues(alpha: 0.7),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          const SeedAccent(size: 22),
          const SizedBox(width: 10),
          Text(
            "Today's entry",
            style: AppText.caveat(
              size: 26,
              weight: FontWeight.w700,
              color: Palette.ink,
            ),
          ),
          const Spacer(),
          Text(
            date,
            style: AppText.caveat(
              size: 20,
              weight: FontWeight.w400,
              color: Palette.ink2,
            ),
          ),
        ],
      ),
    );
  }
}

class _LinedArea extends StatelessWidget {
  final TextEditingController controller;
  const _LinedArea({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _RulePainter())),
          const Positioned(
            top: 100,
            right: 0,
            child: Opacity(
              opacity: 0.5,
              child: LeafAccent(size: 20, rotateDeg: -15),
            ),
          ),
          TextField(
            controller: controller,
            autofocus: true,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            cursorColor: Palette.ink,
            cursorWidth: 2,
            style: AppText.caveat(
              size: 22,
              weight: FontWeight.w400,
              color: Palette.ink,
              height: 28 / 22,
            ),
            decoration: InputDecoration.collapsed(
              hintText: 'What grew today?',
              hintStyle: AppText.caveat(
                size: 22,
                weight: FontWeight.w400,
                color: Palette.inkSoft,
                height: 28 / 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RulePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Palette.inkLine.withValues(alpha: 0.16)
      ..strokeWidth = 1;
    const spacing = 28.0;
    for (var y = spacing; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant _RulePainter old) => false;
}

class _NotebookFooter extends StatelessWidget {
  final bool canSubmit;
  final Future<void> Function() onSubmit;

  const _NotebookFooter({required this.canSubmit, required this.onSubmit});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF4ECD8), Palette.paperEdge],
        ),
        border: Border(
          top: BorderSide(color: Palette.inkSoft, width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'swipe down to close',
            style: AppText.caveat(size: 15, color: Palette.ink2),
          ),
          Opacity(
            opacity: canSubmit ? 1.0 : 0.5,
            child: ChunkyButton(
              variant: ButtonVariant.moss,
              rotateDeg: -3,
              onTap: canSubmit ? onSubmit : null,
              child: const Text('Plant it 🌱'),
            ),
          ),
        ],
      ),
    );
  }
}
