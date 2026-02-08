import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GeminiService {
  static final _apiKey = dotenv.env['GEMINI_API_KEY'];

  static final _baseUrl =
    "https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent";

  static Map<String, String> get _headers => {
    "Content-Type": "application/json",
  };

  /// 🔹 Used for persona scope checking
  static Future<String> sendRawPrompt(String prompt) async {
    final response = await http.post(
      Uri.parse("$_baseUrl?key=$_apiKey"),
      headers: _headers,
      body: jsonEncode({
        "contents": [
          {
            "role": "user",
            "parts": [{"text": prompt}]
          }
        ]
      }),
    );

    if (response.statusCode != 200) {
      throw Exception("Gemini error ${response.statusCode}");
    }

    final data = jsonDecode(response.body);
    return data["candidates"][0]["content"]["parts"][0]["text"];
  }

  /// 🔹 Used for real multi-turn chat
  static Future<String> sendMessage(
      String systemPrompt,
      List<Map<String, String>> history,
      ) async {
    final response = await http.post(
      Uri.parse("$_baseUrl?key=$_apiKey"),
      headers: _headers,
      body: jsonEncode({
        "contents": [
          {
            "role": "user",
            "parts": [
              {
                "text":
                "INSTRUCTION:\n$systemPrompt\n\nFollow this instruction strictly."
              }
            ]
          },
          ...history.map((m) => {
            "role": m["role"],
            "parts": [
              {"text": m["text"]}
            ]
          }),
        ]
      }),
    );

    print("GEMINI STATUS: ${response.statusCode}");
    print("GEMINI BODY: ${response.body}");

    if (response.statusCode != 200) {
      throw Exception("Gemini API error ${response.statusCode}");
    }

    final data = jsonDecode(response.body);
    return data["candidates"][0]["content"]["parts"][0]["text"];
  }
}
