import 'package:flutter/material.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/utils/extensions.dart';

/// Feedback shown over the page: messages and confirmations.
abstract final class AppAlert {
  static void showMessage(BuildContext context, String message) =>
      _show(context, message);

  /// Reports a change that [onUndo] can revert.
  static void showUndo(
    BuildContext context,
    String message, {
    required VoidCallback onUndo,
  }) =>
      _show(
        context,
        message,
        action: SnackBarAction(label: 'Undo', onPressed: onUndo),
      );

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
    SnackBarAction? action,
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
          action: action,
          // Some Flutter versions keep a snackbar with an action on screen.
          showCloseIcon: action != null,
          duration: action == null
              ? AppDurations.snackBar
              : AppDurations.snackBarWithAction,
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
