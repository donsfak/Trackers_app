import 'package:trackers_app/data/assistant/language_model.dart';

/// Answers every prompt with [reply], and records what it was asked.
class FakeLanguageModel implements LanguageModel {
  FakeLanguageModel({this.installed = true, this.reply = ''});

  bool installed;
  String reply;
  Object? installError;
  final prompts = <String>[];

  @override
  String get downloadSize => '590 MB';

  @override
  Future<bool> isInstalled() async => installed;

  @override
  Future<void> install({void Function(int percent)? onProgress}) async {
    if (installError case final error?) throw error;
    onProgress?.call(50);
    onProgress?.call(100);
    installed = true;
  }

  @override
  Future<String> complete({
    required String system,
    required String prompt,
  }) async {
    prompts.add(prompt);
    return reply;
  }

  @override
  Future<void> close() async {}
}
