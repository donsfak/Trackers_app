import 'package:flutter/material.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/utils/extensions.dart';

/// Feedback shown over the page: messages and confirmations.
abstract final class AppAlert {
  static void showMessage(BuildContext context, String message) =>
      _show(context, message);

  static void showError(BuildContext context, String message) => _show(
        context,
        message,
        background: context.colorScheme.error,
        foreground: context.colorScheme.onError,
      );

  static void _show(
    BuildContext context,
    String message, {
    Color? background,
    Color? foreground,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: foreground == null ? null : TextStyle(color: foreground),
          ),
          backgroundColor: background,
          duration: AppDurations.snackBar,
        ),
      );
  }

  /// Asks before deleting. Resolves to true only on an explicit yes.
  static Future<bool> confirmDelete(BuildContext context, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this task?'),
        content: Text('"$title" will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: context.colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }
}
