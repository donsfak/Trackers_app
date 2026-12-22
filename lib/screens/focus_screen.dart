import 'dart:async';
import 'package:flutter/material.dart';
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

class _FocusScreenState extends ConsumerState<FocusScreen> {
  Timer? _timer;
  static const int _focusTime = 25 * 60;
  static const int _shortBreakTime = 5 * 60;
  static const int _longBreakTime = 15 * 60;

  int _remainingTime = _focusTime;
  int _initialTime = _focusTime;
  bool _isRunning = false;
  String _mode = 'Focus'; // Focus, Short Break, Long Break

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    if (_timer != null) return;
    setState(() {
      _isRunning = true;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingTime > 0) {
        setState(() {
          _remainingTime--;
        });
      } else {
        _stopTimer();
        _onComplete();
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    setState(() {
      _isRunning = false;
    });
  }

  void _resetTimer() {
    _stopTimer();
    setState(() {
      _remainingTime = _initialTime;
    });
  }

  void _setMode(String mode, int time) {
    _stopTimer();
    setState(() {
      _mode = mode;
      _initialTime = time;
      _remainingTime = time;
    });
  }

  Future<void> _onComplete() async {
    // Notify user
    await AppNotifications.scheduleNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: "$_mode Session Complete!",
      body: "Time to ${_mode == 'Focus' ? 'take a break' : 'focus'}!",
      scheduledTime: DateTime.now().add(const Duration(seconds: 1)),
    );

    if (mounted) {
      AppAlert.showMessage(context, "$_mode session finished!");
    }
  }

  String _formatTime(int seconds) {
    final int min = seconds ~/ 60;
    final int sec = seconds % 60;
    return '${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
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
      appBar: AppBar(title: Text(_mode), centerTitle: true),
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
                percent: (_initialTime - _remainingTime) / _initialTime,
                center: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_formatTime(_remainingTime), style: text.displayLarge),
                    Text(
                      _isRunning ? 'Running' : 'Paused',
                      style: text.bodyLarge
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
                progressColor: _mode == 'Focus'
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
                    onPressed: _isRunning ? _stopTimer : _startTimer,
                  ),
                  IconButton.filledTonal(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    tooltip: 'Reset',
                    icon: const Icon(Icons.refresh),
                    onPressed: _resetTimer,
                  ),
                ],
              ),
              const Spacer(),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.xs,
                children: [
                  _buildModeChip('Focus', _focusTime),
                  _buildModeChip('Short Break', _shortBreakTime),
                  _buildModeChip('Long Break', _longBreakTime),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeChip(String title, int time) => ChoiceChip(
        label: Text(title),
        selected: _mode == title,
        onSelected: (_) => _setMode(title, time),
      );
}
