import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/foundation.dart';

class AIService {
  static final AIService _instance = AIService._internal();
  factory AIService() => _instance;
  AIService._internal();

  GenerativeModel? _model;

  Future<void> init(String apiKey) async {
    try {
      _model = GenerativeModel(
        model: 'gemini-2.5-flash',
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.7,
          topK: 40,
          topP: 0.95,
          maxOutputTokens: 1024,
        ),
        safetySettings: [
          SafetySetting(HarmCategory.harassment, HarmBlockThreshold.none),
          SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.none),
          SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.none),
          SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.none),
        ],
      );

      // Verify connection
      final success = await testConnection();
      if (!success) {

        _model = GenerativeModel(
          model: 'gemini-2.5-flash-lite',
          apiKey: apiKey,
          generationConfig: GenerationConfig(temperature: 0.7),
        );
      }
    } catch (e) {

    }
  }

  bool get isInitialized => _model != null;

  /// Verify if the AI model is responding
  Future<bool> testConnection() async {
    if (_model == null) return false;
    try {
      final response = await _model!.generateContent([Content.text('Hello')]);
      return response.text != null;
    } catch (e) {

      return false;
    }
  }

  /// Generate smart reply suggestions based on the last few messages
  Future<List<String>> getSmartReplies(List<String> lastMessages) async {
    if (_model == null) return [];

    try {
      final prompt = '''
You are an AI assistant inside a messaging app.
Generate exactly 3 short natural replies.

Rules:
- Maximum 4 words
- Friendly tone
- Human-like responses
- No numbering
- No explanations

Messages:
${lastMessages.join('\n')}
''';
      
      final content = [Content.text(prompt)];
      final response = await _model!.generateContent(content);
      
      if (response.text == null) return [];

      return response.text!
          .split('\n')
          .where((s) => s.trim().isNotEmpty)
          .take(3)
          .map((s) => s.trim().replaceAll(RegExp(r'^[0-9].\s*'), ''))
          .toList();
    } catch (e) {

      return [];
    }
  }

  /// Summarize a conversation
  Future<String?> summarizeChat(List<String> messages) async {
    if (_model == null) return null;

    try {
      final prompt = '''
Summarize this conversation briefly.

Rules:
- Maximum 2 sentences
- Focus only main topic
- Clear and concise

Conversation:
${messages.join('\n')}
''';
      
      final content = [Content.text(prompt)];
      final response = await _model!.generateContent(content);
      
      if (response.text == null || response.text!.isEmpty) {

        return null;
      }

      return response.text?.trim();
    } catch (e) {

      return null;
    }
  }

  /// Rewrite a message in a specific style
  Future<String?> rewriteMessage(String message, String style) async {
    if (_model == null) return null;

    try {
      final response = await _model!.generateContent([
        Content.text('Rewrite this message in $style style:\n$message'),
      ]);

      return response.text?.trim();
    } catch (e) {

      return null;
    }
  }
}
