import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The day chosen in the calendar.
final dateProvider = StateProvider<DateTime>((ref) {
  return DateTime.now();
});
