import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';

/// What "Build my CV" makes: a note (as before), a PDF document or PNG pictures.
enum CvBuildChoice { note, pdf, png }

/// Asks how to prepare the CV before anything is made. Null when the sheet is closed.
Future<CvBuildChoice?> showCvExportSheet(BuildContext context, {required int acceptedCount}) =>
    showModalBottomSheet<CvBuildChoice>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => CvExportSheet(acceptedCount: acceptedCount),
    );

class CvExportSheet extends StatelessWidget {
  const CvExportSheet({super.key, required this.acceptedCount});

  final int acceptedCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final changes = switch (acceptedCount) {
      0 => 'No changes accepted: your CV stays as it is.',
      1 => 'Only the 1 change you accepted is used.',
      _ => 'Only the $acceptedCount changes you accepted are used.',
    };
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const FoxMascot(pose: FoxPose(mood: 0.3, lookY: 0.3), size: 56),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('How should Vori prepare your CV?', style: theme.textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(changes, style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const _Option(
              choice: CvBuildChoice.note,
              icon: Icons.note_add_outlined,
              title: 'Save as a note',
              subtitle: 'Opens in the editor, where you can keep working on it.',
            ),
            const SizedBox(height: AppSpacing.xs),
            const _Option(
              choice: CvBuildChoice.pdf,
              icon: Icons.picture_as_pdf_outlined,
              title: 'PDF document',
              subtitle: 'One clean column with real text, the way ATS systems read it. Share or save it.',
            ),
            const SizedBox(height: AppSpacing.xs),
            const _Option(
              choice: CvBuildChoice.png,
              icon: Icons.image_outlined,
              title: 'PNG image',
              subtitle: 'A sharp picture of each page, ready to send in a message.',
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Made on your phone. It does not use an AI request.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({required this.choice, required this.icon, required this.title, required this.subtitle});

  final CvBuildChoice choice;
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.card,
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('cv-build-${choice.name}'),
        onTap: () => Navigator.of(context).pop(choice),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              Container(
                width: AppSizes.noteIconTile,
                height: AppSizes.noteIconTile,
                decoration: BoxDecoration(
                  color: colors.primaryLight,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(icon, color: colors.primary, size: 22),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
