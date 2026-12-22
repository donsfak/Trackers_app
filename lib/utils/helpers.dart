import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:trackers_app/providers/date_provider.dart';
import 'package:trackers_app/providers/time_provider.dart';
import '../data/models/task.dart';

class Helpers {
  Helpers._();

  // Bornes communes au sélecteur de date et au calendrier
  static final DateTime firstDate = DateTime(2024);
  static final DateTime lastDate = DateTime(2090);

  // Convertit TimeOfDay en String (ex: "6:00 AM")
  static String timeToString(TimeOfDay time) {
    try {
      final DateTime now = DateTime.now();
      final date = DateTime(
        now.year,
        now.month,
        now.day,
        time.hour,
        time.minute,
      );
      return DateFormat.jm().format(date);
    } catch (e) {
      return '12:00 PM'; // Valeur par défaut en cas d'erreur
    }
  }

  static String dateToString(DateTime date, {bool showYear = true}) {
    if (showYear) {
      return DateFormat('d MMM yyyy').format(date);
    }
    return DateFormat('d MMM').format(date);
  }

  // Vérifie si une tâche correspond à la date sélectionnée
  static bool isTaskFromSelectedDate(Task task, DateTime selectedDate) =>
      DateUtils.isSameDay(task.date, selectedDate);

  // Permet à l'utilisateur de sélectionner une date
  static Future<void> selectDate(BuildContext context, WidgetRef ref) async {
    final initialDate = ref.read(dateProvider);
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (pickedDate != null) {
      ref.read(dateProvider.notifier).state = pickedDate;
    }
  }

  // Permet à l'utilisateur de sélectionner une heure
  static Future<void> selectTime(BuildContext context, WidgetRef ref) async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: ref.read(timeProvider),
    );

    if (pickedTime != null) {
      ref.read(timeProvider.notifier).state = pickedTime;
    }
  }

  // Convertit une String en TimeOfDay. Accepte "6:00 AM", quel que soit
  // l'espace utilisé (intl écrit U+202F), et "14:30".
  // Renvoie null si le texte n'est pas une heure.
  static TimeOfDay? stringToTimeOfDay(String time) {
    final match =
        RegExp(r'^(\d{1,2}):(\d{2})\s*([AP]M)?$', caseSensitive: false)
            .firstMatch(time.trim());
    if (match == null) return null;
    var hour = int.parse(match[1]!);
    final minute = int.parse(match[2]!);
    final period = match[3]?.toUpperCase();
    if (minute > 59) return null;
    if (period == null) {
      if (hour > 23) return null;
    } else {
      if (hour < 1 || hour > 12) return null;
      hour = hour % 12 + (period == 'PM' ? 12 : 0);
    }
    return TimeOfDay(hour: hour, minute: minute);
  }

  // Ordre chronologique dans une journée ; les tâches sans heure à la fin
  static int compareByTime(Task a, Task b) {
    int minutes(Task task) {
      final time = stringToTimeOfDay(task.time);
      return time == null ? 24 * 60 : time.hour * 60 + time.minute;
    }

    return minutes(a).compareTo(minutes(b));
  }
}
