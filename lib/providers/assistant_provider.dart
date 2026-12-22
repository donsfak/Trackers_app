import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackers_app/data/assistant/language_model.dart';
import 'package:trackers_app/data/assistant/task_draft_parser.dart';
import 'package:trackers_app/data/assistant/task_prompt.dart';
import 'package:trackers_app/data/models/task.dart';
import 'package:trackers_app/providers/task/task_provider.dart';

/// Released with the assistant screen: a loaded model holds hundreds of MB.
final languageModelProvider = Provider.autoDispose<LanguageModel>((ref) {
  final model = OnDeviceLanguageModel();
  ref.onDispose(model.close);
  return model;
});

enum ModelStatus { checking, missing, downloading, ready, failed }

@immutable
class AssistantMessage {
  const AssistantMessage.user(this.text) : isUser = true;
  const AssistantMessage.assistant(this.text) : isUser = false;

  final String text;
  final bool isUser;
}

@immutable
class AssistantState {
  const AssistantState({
    this.status = ModelStatus.checking,
    this.progress = 0,
    this.messages = const [],
    this.draft,
    this.isThinking = false,
    this.isSaving = false,
  });

  final ModelStatus status;

  /// Download progress, 0-100.
  final int progress;
  final List<AssistantMessage> messages;

  /// The task the model proposed, shown until the user creates or discards it.
  final Task? draft;
  final bool isThinking;
  final bool isSaving;

  AssistantState copyWith({
    ModelStatus? status,
    int? progress,
    List<AssistantMessage>? messages,
    Task? draft,
    bool clearDraft = false,
    bool? isThinking,
    bool? isSaving,
  }) {
    return AssistantState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      messages: messages ?? this.messages,
      draft: clearDraft ? null : draft ?? this.draft,
      isThinking: isThinking ?? this.isThinking,
      isSaving: isSaving ?? this.isSaving,
    );
  }
}

/// Turns what the user types into a task draft. Nothing is saved until the
/// user confirms the draft.
class AssistantNotifier extends Notifier<AssistantState> {
  LanguageModel get _model => ref.read(languageModelProvider);

  @override
  AssistantState build() {
    ref.watch(languageModelProvider);
    Future.microtask(_load);
    return const AssistantState();
  }

  Future<void> _load() async {
    try {
      if (await _model.isInstalled()) {
        await _model.install();
        _set(state.copyWith(status: ModelStatus.ready));
      } else {
        _set(state.copyWith(status: ModelStatus.missing));
      }
    } catch (e) {
      debugPrint('Assistant: $e');
      _set(state.copyWith(status: ModelStatus.failed));
    }
  }

  /// Downloads the model; only ever started by the user.
  Future<void> download() async {
    if (state.status == ModelStatus.downloading) return;
    // Leaving the screen must not drop a download halfway.
    final keepAlive = ref.keepAlive();
    _set(state.copyWith(status: ModelStatus.downloading, progress: 0));
    try {
      await _model.install(
        onProgress: (p) => _set(state.copyWith(progress: p)),
      );
      _set(state.copyWith(status: ModelStatus.ready));
    } catch (e) {
      debugPrint('Assistant download: $e');
      _set(state.copyWith(status: ModelStatus.failed));
    } finally {
      keepAlive.close();
    }
  }

  /// Checks again from the start: a failed download offers to download again.
  Future<void> retry() async {
    if (state.status != ModelStatus.failed) return;
    _set(state.copyWith(status: ModelStatus.checking));
    await _load();
  }

  Future<void> send(String text) async {
    final request = text.trim();
    if (request.isEmpty ||
        state.status != ModelStatus.ready ||
        state.isThinking ||
        state.isSaving) {
      return;
    }
    _set(state.copyWith(
      messages: [...state.messages, AssistantMessage.user(request)],
      isThinking: true,
      clearDraft: true,
    ));
    final now = clock.now();
    try {
      final reply = await _model.complete(
        system: TaskPrompt.system(now),
        prompt: request,
      );
      _set(switch (TaskDraftParser.parse(reply, today: now)) {
        Draft(:final task) => state.copyWith(
            draft: task,
            messages: [
              ...state.messages,
              const AssistantMessage.assistant('Here is the task. Create it?'),
            ],
          ),
        NoDraft(:final message) => state.copyWith(messages: [
            ...state.messages,
            AssistantMessage.assistant(message),
          ]),
      });
    } catch (e) {
      debugPrint('Assistant reply: $e');
      _set(state.copyWith(messages: [
        ...state.messages,
        const AssistantMessage.assistant('Something went wrong. Try again.'),
      ]));
    } finally {
      _set(state.copyWith(isThinking: false));
    }
  }

  /// Saves the draft. Resolves to false when saving failed; the task list
  /// reports why, and the draft stays so nothing typed is lost. A task saved
  /// whose list then failed to reload counts as saved.
  Future<bool> confirm() async {
    final draft = state.draft;
    // A second tap while saving would create the task twice.
    if (draft == null || state.isSaving) return false;
    _set(state.copyWith(isSaving: true));
    final saved = await ref.read(taskProvider.notifier).createTask(draft);
    _set(state.copyWith(isSaving: false));
    if (!saved) return false;
    _set(state.copyWith(clearDraft: true, messages: [
      ...state.messages,
      AssistantMessage.assistant('Created "${draft.title}".'),
    ]));
    return true;
  }

  void discard() {
    if (!state.isSaving) _set(state.copyWith(clearDraft: true));
  }

  /// Ignores results that arrive after the screen was closed.
  void _set(AssistantState next) {
    if (ref.mounted) state = next;
  }
}

final assistantProvider =
    NotifierProvider.autoDispose<AssistantNotifier, AssistantState>(
  AssistantNotifier.new,
);
