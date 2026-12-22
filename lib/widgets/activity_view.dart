import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/providers/heatmap_provider.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/activity_heatmap.dart';
import 'package:trackers_app/widgets/empty_state.dart';

/// The activity tab: completed tasks per day since the start of the year.
class ActivityView extends ConsumerWidget {
  const ActivityView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text('Activity', style: context.textTheme.displaySmall),
        ),
        Expanded(
          child: ref.watch(heatmapDataProvider).when(
                data: (datasets) => datasets.isEmpty
                    ? const EmptyState(
                        icon: Icons.bar_chart,
                        message: 'Complete a task to see your activity here.',
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: ActivityHeatmap(
                          startDate: DateTime(DateTime.now().year),
                          datasets: datasets,
                        ),
                      ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => const EmptyState.error(
                  message: 'Your activity could not be loaded.',
                ),
              ),
        ),
      ],
    );
  }
}
