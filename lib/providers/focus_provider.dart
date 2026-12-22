import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/utils/app_notifications.dart';

enum FocusMode {
  focus('Focus', FocusSession._defaultDuration),
  shortBreak('Short Break', Duration(minutes: 5)),
  longBreak('Long Break', Duration(minutes: 15));

  const FocusMode(this.label, this.duration);

  final String label;
  final Duration duration;
}

@immutable
class FocusSession {
  const FocusSession({
    this.mode = FocusMode.focus,
    this.task,
    this.endsAt,
    this.remaining = _defaultDuration,
    this.finished = false,
  });

  static const _defaultDuration = Duration(minutes: 25);

  final FocusMode mode;

  /// The task the session was started for, if any.
  final Task? task;

  /// When the running session ends; null while paused. The time left is always
  /// computed from it, so a suspended app cannot make the timer drift.
  final DateTime? endsAt;

  final Duration remaining;

  /// Whether the last session ran to its end, rather than being stopped.
  final bool finished;

  bool get isRunning => endsAt != null;

  /// The time left as mm:ss, rounded up: 0:00 shows only once it is over.
  String get remainingLabel {
    final seconds = (remaining.inMilliseconds / 1000).ceil();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(seconds ~/ 60)}:${two(seconds % 60)}';
  }

  double get progress =>
      1 - remaining.inMilliseconds / mode.duration.inMilliseconds;
}

/// The focus timer. It belongs to the app, not to the focus screen, so it
/// keeps running while the user is elsewhere.
class FocusTimerNotifier extends Notifier<FocusSession> {
  Timer? _ticker;

  @override
  FocusSession build() {
    ref.onDispose(() => _ticker?.cancel());
    return const FocusSession();
  }

  void start({Task? task}) {
    if (state.isRunning) return;
    final endsAt = clock.now().add(state.remaining);
    state = FocusSession(
      mode: state.mode,
      task: task ?? state.task,
      endsAt: endsAt,
      remaining: state.remaining,
    );
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    // Scheduled now, so that it rings even if the app is suspended by then.
    AppNotifications.scheduleNotification(
      id: AppNotifications.focusId,
      title: '${state.mode.label} session complete!',
      body: state.mode == FocusMode.focus
          ? 'Time to take a break!'
          : 'Time to focus!',
      scheduledTime: endsAt,
    );
  }

  void pause() {
    if (!state.isRunning) return;
    _cancelNotification();
    _stop(_timeLeft(state.endsAt!));
  }

  void reset() => setMode(state.mode);

  void setMode(FocusMode mode) {
    if (state.isRunning) _cancelNotification();
    _ticker?.cancel();
    state =
        FocusSession(mode: mode, task: state.task, remaining: mode.duration);
  }

  void _tick() {
    final left = _timeLeft(state.endsAt!);
    if (left > Duration.zero) {
      state = FocusSession(
        mode: state.mode,
        task: state.task,
        endsAt: state.endsAt,
        remaining: left,
      );
    } else {
      _stop(state.mode.duration, finished: true);
    }
  }

  /// Stops with [left] on the timer.
  void _stop(Duration left, {bool finished = false}) {
    _ticker?.cancel();
    state = FocusSession(
      mode: state.mode,
      task: state.task,
      remaining: left,
      finished: finished,
    );
  }

  Duration _timeLeft(DateTime endsAt) {
    final left = endsAt.difference(clock.now());
    return left.isNegative ? Duration.zero : left;
  }

  Future<void> _cancelNotification() async {
    try {
      await AppNotifications.cancel(AppNotifications.focusId);
    } catch (e) {
      debugPrint('Focus notification error: $e');
    }
  }
}

final focusTimerProvider =
    NotifierProvider<FocusTimerNotifier, FocusSession>(FocusTimerNotifier.new);
