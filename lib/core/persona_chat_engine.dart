import '../models/chat_message.dart';
import 'gemini_service.dart';
import 'personas.dart';

class PersonaChatEngine {
  Persona persona;
  final List<ChatMessage> _history = [];
  
  PersonaChatEngine({required this.persona});

  void changePersona(Persona newPersona) {
    persona = newPersona;
    _history.clear();
  }

  /// MAIN CHAT ENTRY
  Future<ChatMessage> send(String userMessage) async {
    final allowed = await _isQuestionWithinPersonaScope(userMessage);

    if (!allowed) {
      final suggested = await _recommendPersona(userMessage);

      return ChatMessage(
        role: "system",
        text: "I'm not the right persona for that question.",
        type: MessageType.personaRedirect,
        suggestedPersona: suggested,
      );
    }

    // save user message
    _history.add(ChatMessage(role: "user", text: userMessage));

    final response = await GeminiService.sendMessage(
      persona.systemPrompt,
      _history
          .map((m) => {
        "role": m.role,
        "text": m.text,
      })
          .toList(),
    );

    final modelMessage = ChatMessage(
      role: "model",
      text: response,
    );

    _history.add(modelMessage);
    return modelMessage;
  }

  /// 🔍 CHECK IF QUESTION FITS CURRENT PERSONA
  Future<bool> _isQuestionWithinPersonaScope(String question) async {
    final prompt = """
You are a strict classifier AI.

Persona:
${persona.label}

Description:
${persona.description}

User question:
"$question"

- Examples:
  - Question: "How do I code a website?" for Web Expert -> YES
  - Question: "What is the weather?" for Web Expert -> NO
  
""";

    final result = await GeminiService.sendRawPrompt(prompt);
    print("SCOPE CHECK RESULT: '$result'");  // Add this  
    return result.trim().toUpperCase() == "YES";
  }

  /// 🎯 FIND THE CORRECT PERSONA
  Future<String> _recommendPersona(String question) async {
    final prompt = """
You are a routing AI.

Available personas:
- Lawyer
- Web Expert
- English Teacher
- Manny Pacquiao
- Historian

User question:
"$question"

Rules:
- Respond with ONLY ONE persona name from the list
- No explanations
""";

    final result = await GeminiService.sendRawPrompt(prompt);
    return result.trim();
  }
  List<ChatMessage> get history => _history;
}
