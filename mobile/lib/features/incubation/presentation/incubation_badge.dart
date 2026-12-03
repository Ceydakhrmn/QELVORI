import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';
import '../../notes/domain/note.dart';

/// Vori's face, still: the head with both pupils at rest. Cheap enough for every card in a list,
/// unlike the animated mascot.
class VoriFace extends StatelessWidget {
  const VoriFace({super.key, this.size = 18});

  /// The width of the head.
  final double size;

  @override
  Widget build(BuildContext context) {
    final w = size;
    final h = size / FoxLayout.headAspect;
    final pupilW = FoxLayout.pupil.width * w;
    final pupilH = FoxLayout.pupil.height * h;
    return ExcludeSemantics(
      child: SizedBox(
        width: w,
        height: h,
        child: Stack(
          children: [
            Positioned.fill(child: Image.asset('assets/images/fox/fox_head.png', fit: BoxFit.fill)),
            for (final eye in [FoxLayout.leftEye, FoxLayout.rightEye])
              Positioned(
                left: (eye.left + eye.width / 2) * w - pupilW / 2,
                top: (eye.top + eye.height / 2) * h - pupilH / 2,
                width: pupilW,
                height: pupilH,
                child: Image.asset('assets/images/fox/fox_pupil.png', fit: BoxFit.fill),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Incubating · 1/3" while layers are coming, "Incubated · 3/3" when all three are there.
String incubationLabel(int stage) =>
    stage >= Note.incubationStages ? 'Incubated · 3/3' : 'Incubating · $stage/${Note.incubationStages}';

/// When the next layer comes, e.g. "Next layer in 18 h".
String nextLayerLabel(Note note, DateTime now) {
  final next = note.nextIncubationAt;
  if (note.incubationDone) {
    return 'All 3 layers are in';
  }
  if (next == null || !next.isAfter(now)) {
    return 'Next layer any moment';
  }
  final left = next.difference(now);
  if (left.inHours >= 1) {
    return 'Next layer in ${left.inHours + (left.inMinutes % 60 >= 30 ? 1 : 0)} h';
  }
  return 'Next layer in ${left.inMinutes < 1 ? 1 : left.inMinutes} min';
}

/// The incubation pill with Vori on it, for note cards and the note screen.
class IncubationBadge extends StatelessWidget {
  const IncubationBadge({super.key, required this.stage});

  final int stage;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final done = stage >= Note.incubationStages;
    return Semantics(
      label: done ? 'Idea incubated, 3 of 3 layers' : 'Idea incubating, $stage of 3 layers',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: done ? colors.primary : colors.primaryLight,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 10, 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const VoriFace(size: 18),
              const SizedBox(width: AppSpacing.xxs),
              Flexible(
                child: Text(
                  incubationLabel(stage),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: done ? colors.onPrimary : colors.onPrimaryLight, fontWeight: FontWeight.w700),
                ),
              ),
              if (done) ...[const SizedBox(width: 2), Icon(Icons.check_rounded, size: 14, color: colors.onPrimary)],
            ],
          ),
        ),
      ),
    );
  }
}

/// Under the note's title: the badge, three dots for the layers and when the next one comes.
class IncubationStrip extends StatelessWidget {
  const IncubationStrip({super.key, required this.note, required this.now});

  final Note note;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final stage = note.incubationStage ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          IncubationBadge(stage: stage),
          const SizedBox(width: AppSpacing.xs),
          for (var i = 1; i <= Note.incubationStages; i++)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(right: 3),
              decoration: BoxDecoration(color: i <= stage ? colors.primary : colors.border, shape: BoxShape.circle),
            ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              nextLayerLabel(note, now),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
