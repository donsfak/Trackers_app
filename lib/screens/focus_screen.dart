import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/config/theme/theme.dart';

class FocusScreen extends ConsumerStatefulWidget {
  final Task? task;

  const FocusScreen({super.key, this.task});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

enum FocusMode {
  focus('Focus', Duration(minutes: 25)),
  shortBreak('Short Break', Duration(minutes: 5)),
  longBreak('Long Break', Duration(minutes: 15));

  const FocusMode(this.label, this.duration);

  final String label;
  final Duration duration;
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  FocusMode _mode = FocusMode.focus;

  /// When the running session ends; null while paused. The time left is always
  /// computed from it, so a suspended app cannot make the timer drift.
  DateTime? _endsAt;

  /// The time left while paused.
  Duration _paused = FocusMode.focus.duration;
  Timer? _ticker;

  bool get _isRunning => _endsAt != null;

  Duration get _remaining {
    final left = _endsAt?.difference(clock.now()) ?? _paused;
    return left.isNegative ? Duration.zero : left;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    if (_isRunning) _cancelNotification();
    super.dispose();
  }

  void _start() {
    final endsAt = clock.now().add(_paused);
    setState(() => _endsAt = endsAt);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    // Scheduled now, so that it rings even if the app is suspended by then.
    AppNotifications.scheduleNotification(
      id: AppNotifications.focusId,
      title: '${_mode.label} session complete!',
      body:
          _mode == FocusMode.focus ? 'Time to take a break!' : 'Time to focus!',
      scheduledTime: endsAt,
    );
  }

  void _tick() {
    if (_remaining > Duration.zero) return setState(() {});
    _stop(_mode.duration);
    HapticFeedback.mediumImpact();
    AppAlert.showMessage(context, '${_mode.label} session finished!');
  }

  /// Stops with [left] on the timer.
  void _stop(Duration left) {
    _ticker?.cancel();
    setState(() {
      _endsAt = null;
      _paused = left;
    });
  }

  void _pause() {
    _cancelNotification();
    _stop(_remaining);
  }

  void _reset() => _setMode(_mode);

  void _setMode(FocusMode mode) {
    if (_isRunning) _cancelNotification();
    _stop(mode.duration);
    setState(() => _mode = mode);
  }

  Future<void> _cancelNotification() async {
    try {
      await AppNotifications.cancel(AppNotifications.focusId);
    } catch (e) {
      debugPrint('Focus notification error: $e');
    }
  }

  String _format(Duration duration) {
    // Rounded up: 0:00 shows only when the session is over.
    final seconds = (duration.inMilliseconds / 1000).ceil();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(seconds ~/ 60)}:${two(seconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    // Dark in both themes on purpose: a focus session dims the screen.
    return Theme(data: darkMode, child: Builder(builder: _buildPage));
  }

  Widget _buildPage(BuildContext context) {
    final colors = context.colorScheme;
    final text = context.textTheme;
    final task = widget.task;

    return Scaffold(
      appBar: AppBar(title: Text(_mode.label), centerTitle: true),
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
                percent: 1 -
                    _remaining.inMilliseconds / _mode.duration.inMilliseconds,
                center: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_format(_remaining), style: text.displayLarge),
                    Text(
                      _isRunning ? 'Running' : 'Paused',
                      style: text.bodyLarge
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
                progressColor: _mode == FocusMode.focus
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
                    tooltip: _isRunning ? 'Pause' : 'Start',
                    icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                    onPressed: _isRunning ? _pause : _start,
                  ),
                  IconButton.filledTonal(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    tooltip: 'Reset',
                    icon: const Icon(Icons.refresh),
                    onPressed: _reset,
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
                      selected: _mode == mode,
                      onSelected: (_) => _setMode(mode),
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
