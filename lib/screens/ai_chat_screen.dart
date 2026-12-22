import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/data/data.dart';
import 'package:trackers_app/providers/providers.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/widgets.dart';

/// Creates tasks from a sentence, with a model that runs on the phone.
class AiChatScreen extends ConsumerStatefulWidget {
  static AiChatScreen builder(BuildContext context, GoRouterState state) =>
      const AiChatScreen();

  const AiChatScreen({super.key});

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _send() {
    final text = _textController.text;
    if (text.trim().isEmpty) return;
    _textController.clear();
    ref.read(assistantProvider.notifier).send(text);
  }

  Future<void> _confirm() async {
    final created = await ref.read(assistantProvider.notifier).confirm();
    if (created && mounted) AppAlert.showMessage(context, 'Task created!');
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: AppDurations.scroll,
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(assistantProvider);
    final notifier = ref.read(assistantProvider.notifier);
    ref.listen(
      assistantProvider.select((s) => (s.messages.length, s.draft)),
      (_, __) => _scrollToBottom(),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('AI Assistant')),
      body: switch (state.status) {
        ModelStatus.checking => const Center(
            child: CircularProgressIndicator(),
          ),
        ModelStatus.missing => _ModelSetup(
            icon: Icons.download,
            message: 'The assistant runs on your phone, with no account and '
                'no internet once set up. It needs a one-time download of '
                '${ref.read(languageModelProvider).downloadSize}.',
            action: AppButton(
              label: 'Download model',
              icon: Icons.download,
              onPressed: notifier.download,
            ),
          ),
        ModelStatus.downloading => _Downloading(progress: state.progress),
        ModelStatus.failed => _ModelSetup(
            isError: true,
            message: 'The model could not be set up. Check your connection '
                'and free space, then try again.',
            action: AppButton(
              label: 'Try again',
              icon: Icons.refresh,
              variant: AppButtonVariant.secondary,
              onPressed: notifier.retry,
            ),
          ),
        ModelStatus.ready => Column(
            children: [
              Expanded(
                child: state.messages.isEmpty
                    ? const EmptyState(
                        icon: Icons.auto_fix_high,
                        message: 'Describe a task and its date to create it.',
                      )
                    : ListView(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        children: [
                          for (final message in state.messages)
                            _Bubble(message: message),
                          if (state.draft case final draft?)
                            _DraftCard(
                              task: draft,
                              isSaving: state.isSaving,
                              onCreate: _confirm,
                              onDiscard: notifier.discard,
                            ),
                        ],
                      ),
              ),
              if (state.isThinking)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.xs),
                  child: LinearProgressIndicator(semanticsLabel: 'Thinking'),
                ),
              _InputRow(
                controller: _textController,
                enabled: !state.isThinking && !state.isSaving,
                onSend: _send,
              ),
            ],
          ),
      },
    );
  }
}

/// Explains why the model is not there yet, with what to do about it.
class _ModelSetup extends StatelessWidget {
  const _ModelSetup({
    required this.message,
    required this.action,
    this.icon = Icons.error_outline,
    this.isError = false,
  });

  final IconData icon;
  final String message;
  final Widget action;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // EmptyState brings its own padding.
            isError
                ? EmptyState.error(message: message)
                : EmptyState(icon: icon, message: message),
            action,
          ],
        ),
      ),
    );
  }
}

class _Downloading extends StatelessWidget {
  const _Downloading({required this.progress});

  final int progress;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // EmptyState brings its own padding; the bar matches it.
          const EmptyState(
            icon: Icons.download,
            message: 'Downloading the model. You can leave this screen.',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: LinearProgressIndicator(
              value: progress / 100,
              semanticsLabel: 'Download progress',
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$progress%',
            style: context.textTheme.bodyMedium
                ?.copyWith(color: context.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final AssistantMessage message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final isUser = message.isUser;
    return Semantics(
      label: isUser ? 'You' : 'Assistant',
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          padding: const EdgeInsets.all(AppSpacing.sm),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.8,
          ),
          decoration: BoxDecoration(
            color: isUser ? colors.primaryContainer : colors.secondaryContainer,
            borderRadius: BorderRadius.circular(AppRadius.lg).copyWith(
              bottomRight: isUser ? Radius.zero : null,
              bottomLeft: isUser ? null : Radius.zero,
            ),
          ),
          child: Text(
            message.text,
            style: context.textTheme.bodyMedium?.copyWith(
              color: isUser
                  ? colors.onPrimaryContainer
                  : colors.onSecondaryContainer,
            ),
          ),
        ),
      ),
    );
  }
}

/// The task the model proposed. Nothing is saved before "Create task".
class _DraftCard extends StatelessWidget {
  const _DraftCard({
    required this.task,
    required this.isSaving,
    required this.onCreate,
    required this.onDiscard,
  });

  final Task task;
  final bool isSaving;
  final VoidCallback onCreate;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return AppCard(
      title: task.title,
      subtitle: task.note.isEmpty ? null : task.note,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // The label next to it already names the category.
              ExcludeSemantics(child: CategoryIcon(category: task.category)),
              AppBadge(
                label: Helpers.dateToString(task.date),
                icon: Icons.event,
              ),
              if (task.time.isNotEmpty)
                AppBadge(label: task.time, icon: Icons.access_time),
              Text(
                task.category.label,
                style: context.textTheme.labelSmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              AppButton(
                label: 'Create task',
                icon: Icons.add,
                isLoading: isSaving,
                onPressed: onCreate,
              ),
              AppButton(
                label: 'Discard',
                icon: Icons.close,
                variant: AppButtonVariant.secondary,
                onPressed: isSaving ? null : onDiscard,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InputRow extends StatelessWidget {
  const _InputRow({
    required this.controller,
    required this.enabled,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.send,
                decoration: const InputDecoration(
                  hintText: 'Ask me to create a task...',
                ),
                onSubmitted: enabled ? (_) => onSend() : null,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            IconButton.filled(
              onPressed: enabled ? onSend : null,
              tooltip: 'Send',
              icon: const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}
