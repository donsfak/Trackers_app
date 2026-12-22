import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The day chosen in the calendar.
class SelectedDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => DateTime.now();

  void selectDay(DateTime day) => state = day;
}

final dateProvider =
    NotifierProvider<SelectedDateNotifier, DateTime>(SelectedDateNotifier.new);
