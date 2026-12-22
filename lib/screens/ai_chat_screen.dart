import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trackers_app/config/theme/app_tokens.dart';
import 'package:trackers_app/data/assistant/gemini_client.dart';
import 'package:trackers_app/providers/assistant/task_assistant_provider.dart';
import 'package:trackers_app/providers/providers.dart';
import 'package:trackers_app/utils/utils.dart';
import 'package:trackers_app/widgets/widgets.dart';

class AiChatScreen extends ConsumerStatefulWidget {
  static AiChatScreen builder(BuildContext context, GoRouterState state) =>
      const AiChatScreen();

  const AiChatScreen({super.key});

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<({bool isUser, String message})> _history = [];
  bool _loading = false;

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final assistant = ref.read(taskAssistantProvider);
    final message = _textController.text.trim();
    if (assistant == null || message.isEmpty || _loading) return;

    setState(() {
      _history.add((isUser: true, message: message));
      _loading = true;
      _textController.clear();
    });
    _scrollToBottom();

    String answer;
    var createdCount = 0;
    try {
      final reply = await assistant.send(message);
      answer = reply.text;
      createdCount = reply.created.length;
    } on AssistantException catch (e) {
      answer = e.message;
      // Nothing was done: give the text back, ready to send again.
      if (mounted && _textController.text.isEmpty) {
        _textController.text = message;
      }
    }
    if (!mounted) return;

    setState(() {
      _history.add((isUser: false, message: answer));
      _loading = false;
    });
    _scrollToBottom();
    // A failed reload is already on screen: do not cover it.
    if (createdCount > 0 && ref.read(taskProvider).error == null) {
      AppAlert.showMessage(
        context,
        createdCount == 1 ? 'Task created!' : '$createdCount tasks created!',
      );
    }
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
    final colors = context.colorScheme;
    final hasAssistant = ref.watch(taskAssistantProvider) != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Assistant'),
      ),
      body: !hasAssistant
          ? const EmptyState.error(
              message: 'The assistant needs a Gemini API key. '
                  'Add GEMINI_API_KEY to .env, then rebuild the app.',
            )
          : SafeArea(
              child: Column(
              children: [
                Expanded(
                  child: _history.isEmpty
                      ? const EmptyState(
                          icon: Icons.auto_fix_high,
                          message: 'Describe a task and its date to create it.',
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          itemCount: _history.length,
                          itemBuilder: (context, index) {
                            final item = _history[index];
                            final isUser = item.isUser;
                            return Align(
                              alignment: isUser
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.only(
                                    bottom: AppSpacing.sm),
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.sizeOf(context).width * 0.8,
                                ),
                                decoration: BoxDecoration(
                                  color: isUser
                                      ? colors.primaryContainer
                                      : colors.secondaryContainer,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.lg)
                                          .copyWith(
                                    bottomRight: isUser
                                        ? Radius.zero
                                        : const Radius.circular(AppRadius.lg),
                                    bottomLeft: !isUser
                                        ? Radius.zero
                                        : const Radius.circular(AppRadius.lg),
                                  ),
                                ),
                                child: MarkdownBody(
                                  data: item.message,
                                  styleSheet: MarkdownStyleSheet(
                                    p: context.textTheme.bodyMedium?.copyWith(
                                        color: isUser
                                            ? colors.onPrimaryContainer
                                            : colors.onSecondaryContainer),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(AppSpacing.xs),
                    child: LinearProgressIndicator(),
                  ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _textController,
                          decoration: InputDecoration(
                            hintText: 'Ask me to create a task...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadius.xl),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                                vertical: AppSpacing.sm),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      IconButton.filled(
                        onPressed: _loading ? null : _sendMessage,
                        tooltip: 'Send',
                        icon: const Icon(Icons.send),
                      ),
                    ],
                  ),
                ),
              ],
            )),
    );
  }
}
