import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackers_app/data/assistant/gemini_client.dart';
import 'package:trackers_app/providers/assistant/task_assistant.dart';
import 'package:trackers_app/providers/task/task_provider.dart';

/// Null without an API key.
///
/// The key ships inside the app, where anyone holding the app can read it.
/// Before publishing, replace this client with one that calls a backend.
final geminiClientProvider = Provider.autoDispose<GeminiClient?>((ref) {
  final apiKey = (dotenv.env['GEMINI_API_KEY'] ?? '').trim();
  if (apiKey.isEmpty) return null;
  final model = (dotenv.env['GEMINI_MODEL'] ?? '').trim();
  final client = GeminiClient(
    apiKey: apiKey,
    model: model.isEmpty ? GeminiClient.defaultModel : model,
  );
  ref.onDispose(client.close);
  return client;
});

/// One conversation, forgotten when the screen closes. Null without a key.
final taskAssistantProvider = Provider.autoDispose<TaskAssistant?>((ref) {
  final client = ref.watch(geminiClientProvider);
  if (client == null) return null;
  return TaskAssistant(
    client: client,
    createTask: ref.watch(taskProvider.notifier).createTask,
  );
});
