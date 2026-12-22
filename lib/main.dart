import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackers_app/app/trackers_app.dart';
import 'package:trackers_app/utils/utils.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppNotifications.init();

  runApp(const ProviderScope(child: TrackersApp()));
}
