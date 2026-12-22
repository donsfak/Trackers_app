import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:trackers_app/config/theme/theme.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/providers/providers.dart';
import 'package:trackers_app/utils/utils.dart';

/// Shows the app-wide focus timer, which keeps running after leaving it.
class FocusScreen extends ConsumerWidget {
  final Task? task;

  const FocusScreen({super.key, this.task});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(focusTimerProvider, (previous, next) {
      if (next.finished && !(previous?.finished ?? false)) {
        HapticFeedback.mediumImpact();
        AppAlert.showMessage(context, '${next.mode.label} session finished!');
      }
    });

    // Dark in both themes on purpose: a focus session dims the screen.
    return Theme(
      data: darkMode,
      child: Builder(builder: (context) => _buildPage(context, ref)),
    );
  }

  Widget _buildPage(BuildContext context, WidgetRef ref) {
    final session = ref.watch(focusTimerProvider);
    final timer = ref.read(focusTimerProvider.notifier);
    final colors = context.colorScheme;
    final text = context.textTheme;
    // A running session keeps the task it was started for.
    final task = session.isRunning ? session.task : this.task;

    return Scaffold(
      appBar: AppBar(title: Text(session.mode.label), centerTitle: true),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              if (task != null)
                Text(
                  'Focusing on: ${task.title}',
                  style:
                      text.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              const Spacer(),
              CircularPercentIndicator(
                radius: 140,
                lineWidth: AppSpacing.md,
                percent: session.progress,
                center: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(session.remainingLabel, style: text.displayLarge),
                    Text(
                      session.isRunning ? 'Running' : 'Paused',
                      style: text.bodyLarge
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
                progressColor: session.mode == FocusMode.focus
                    ? context.appColors.accent
                    : context.appColors.success,
                backgroundColor: colors.surfaceContainerHigh,
                circularStrokeCap: CircularStrokeCap.round,
                animation: true,
                animateFromLastPercent: true,
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpacing.lg,
                children: [
                  IconButton.filled(
                    iconSize: AppIconSize.xl,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    tooltip: session.isRunning ? 'Pause' : 'Start',
                    icon: Icon(
                        session.isRunning ? Icons.pause : Icons.play_arrow),
                    onPressed: session.isRunning
                        ? timer.pause
                        : () => timer.start(task: task),
                  ),
                  IconButton.filledTonal(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    tooltip: 'Reset',
                    icon: const Icon(Icons.refresh),
                    onPressed: timer.reset,
                  ),
                ],
              ),
              const Spacer(),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.xs,
                children: [
                  for (final mode in FocusMode.values)
                    ChoiceChip(
                      label: Text(mode.label),
                      selected: session.mode == mode,
                      onSelected: (_) => timer.setMode(mode),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
