import 'package:flutter_gemma/flutter_gemma.dart';

/// A model that answers one prompt at a time.
///
/// The assistant only depends on this, so tests and other engines can stand in
/// for the on-device one.
abstract interface class LanguageModel {
  /// The download size, for the user to agree to before it starts.
  String get downloadSize;

  Future<bool> isInstalled();

  /// Downloads the model if needed and loads it. [onProgress] gets 0-100.
  Future<void> install({void Function(int percent)? onProgress});

  /// Answers [prompt] in a fresh conversation, so requests stay independent.
  Future<String> complete({required String system, required String prompt});

  /// Frees the memory the loaded model holds.
  Future<void> close();
}

/// Qwen3 0.6B (Apache 2.0), run on the phone through flutter_gemma.
///
/// No API key: the model is downloaded once from a public repository and
/// everything runs offline after that.
class OnDeviceLanguageModel implements LanguageModel {
  static const _url =
      'https://huggingface.co/litert-community/Qwen3-0.6B/resolve/main/Qwen3-0.6B.litertlm';
  static const _fileName = 'Qwen3-0.6B.litertlm';

  InferenceModel? _model;
  Future<void>? _initialized;

  @override
  String get downloadSize => '590 MB';

  Future<void> _initialize() => _initialized ??= FlutterGemma.initialize();

  @override
  Future<bool> isInstalled() async {
    await _initialize();
    return FlutterGemma.isModelInstalled(_fileName);
  }

  @override
  Future<void> install({void Function(int percent)? onProgress}) async {
    await _initialize();
    // Skips the download when the file is already there, and makes it the
    // active model either way.
    await FlutterGemma.installModel(
      modelType: ModelType.qwen3,
      fileType: ModelFileType.litertlm,
    ).fromNetwork(_url).withProgress((p) => onProgress?.call(p)).install();
    _model ??= await FlutterGemma.getActiveModel(maxTokens: 1024);
  }

  @override
  Future<String> complete({
    required String system,
    required String prompt,
  }) async {
    final model = _model;
    if (model == null) throw StateError('install() must complete first.');
    final chat = await model.createChat(
      systemInstruction: system,
      modelType: ModelType.qwen3,
      // Extraction, not conversation: the most likely answer every time.
      temperature: 0,
      topK: 1,
    );
    try {
      await chat.addQueryChunk(Message.text(text: prompt, isUser: true));
      final response = await chat.generateChatResponse();
      return response is TextResponse ? response.token : '';
    } finally {
      await chat.close();
    }
  }

  @override
  Future<void> close() async {
    await _model?.close();
    _model = null;
  }
}
