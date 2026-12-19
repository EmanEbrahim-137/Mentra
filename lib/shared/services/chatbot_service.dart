import 'package:google_generative_ai/google_generative_ai.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

class ChatbotService {
  static final ChatbotService _instance = ChatbotService._internal();
  factory ChatbotService() => _instance;
  static ChatbotService get instance => _instance;
  ChatbotService._internal();

  static const List<String> _models = [
    'gemini-3.1-flash-lite',
    'gemini-4-hydrogen',
  ];

  // Pass via: flutter run --dart-define=GEMINI_API_KEY=your_key
  // In production, call Gemini from a backend (e.g., Firebase Cloud Function) instead.
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');

  GenerativeModel? _model;
  ChatSession? _chat;
  String? _activeModelName;
  final List<ChatMessage> _history = [];

  bool get isInitialized => _model != null;
  List<ChatMessage> get history => List.unmodifiable(_history);

  Future<void> initialize({String? modelName}) async {
    final targetModel = modelName ?? _models.first;
    if (_model != null && _activeModelName == targetModel) return;

    if (_apiKey.isEmpty) {
      throw StateError('GEMINI_API_KEY is not configured. Pass --dart-define=GEMINI_API_KEY=...');
    }

    _activeModelName = targetModel;
    _model = GenerativeModel(
      model: targetModel,
      apiKey: _apiKey,
      systemInstruction: Content.text(_buildSystemPrompt()),
    );

    _chat = _model!.startChat(
      history: _history
          .map((m) => m.isUser
              ? Content.text(m.text)
              : Content.model([TextPart(m.text)]))
          .toList(),
    );
  }

  void clearHistory() {
    _history.clear();
    _chat = _model?.startChat();
  }

  Future<String> sendMessage(String message) async {
    try {
      final response = await _sendWithFallback(message);
      final responseText = response.text ?? 'No response received.';

      _history.add(ChatMessage(
        text: message,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _history.add(ChatMessage(
        text: responseText,
        isUser: false,
        timestamp: DateTime.now(),
      ));

      return responseText;
    } catch (e) {
      print('Error sending message to Gemini: $e');
      return 'The assistant is temporarily busy. Please try again in a moment.';
    }
  }

  Future<GenerateContentResponse> _sendWithFallback(String message) async {
    Object? lastError;

    for (final modelName in _models) {
      await initialize(modelName: modelName);

      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          return await _chat!.sendMessage(Content.text(message));
        } on GenerativeAIException catch (e) {
          lastError = e;
          final isTransient = e.message.contains('503') ||
              e.message.contains('UNAVAILABLE') ||
              e.message.contains('429');
          if (!isTransient) rethrow;

          if (attempt == 0) {
            await Future.delayed(const Duration(seconds: 1));
          }
        }
      }
    }

    throw lastError ?? GenerativeAIException('All models are currently busy.');
  }

  String _buildSystemPrompt() {
    return '''You are a facility management assistant for Mentara.
Help employees with temporary maintenance workarounds, safety precautions, and what to include in a maintenance ticket.

Response rules:
- Keep every reply under 60 words (2-3 short sentences or up to 3 brief bullet points).
- No greetings, filler, or repetition. Give only the most actionable steps.
- If a situation is dangerous, lead with one short line advising immediate evacuation or calling emergency services.''';
  }
}