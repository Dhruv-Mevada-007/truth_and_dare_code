import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform, SocketException, HttpException;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../models/game_models.dart';
import '../models/player.dart';
import 'api_exception.dart';

/// Talks to the Django backend. All Mistral AI calls are proxied through
/// the server (see /api/ai/suggest/) — the Flutter app never holds the
/// Mistral API key directly.
class ApiService {
  /// Update this to your deployed backend URL when not running locally.
  /// - Android emulator: use 10.0.2.2 instead of localhost
  /// - iOS simulator / web / desktop: localhost works
  /// - Physical device: use your machine's LAN IP, e.g. http://192.168.1.5:8000
  static String baseUrl = _defaultBaseUrl();

  static String _defaultBaseUrl() {
    // kIsWeb must be checked FIRST: Platform.isAndroid throws an
    // "Unsupported operation" error on Flutter Web before we ever get to
    // read it, since dart:io's Platform class has no browser support.
    if (kIsWeb) {
      return 'https://truthanddarecode-production.up.railway.app/api';
    }
    if (Platform.isAndroid) {
      return 'https://truthanddarecode-production.up.railway.app/api';
    }
    return 'https://truthanddarecode-production.up.railway.app/api';
  }

  static Uri _u(String path, [Map<String, String>? query]) {
    return Uri.parse('$baseUrl$path').replace(queryParameters: query);
  }

  static Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  static Future<http.Response> _safeRequest(
    Future<http.Response> Function() request,
  ) async {
    try {
      return await request().timeout(const Duration(seconds: 20));
    } on SocketException {
      throw NetworkUnavailableException();
    } on HttpException {
      throw NetworkUnavailableException();
    } on http.ClientException catch (e) {
      // This is what the http package throws on Flutter Web for network
      // failures (e.g. CORS block, server unreachable) — dart:io's
      // SocketException is never thrown in a browser context.
      throw NetworkUnavailableException(
        "Can't reach the server (${e.message}). If you're running on web, "
        'make sure the Django backend is running and CORS is enabled.',
      );
    } on TimeoutException {
      throw NetworkUnavailableException(
        'The server took too long to respond. Check that it is running and reachable.',
      );
    } on FormatException {
      throw NetworkUnavailableException('Received an unexpected response from the server.');
    }
  }

  static dynamic _decodeOrThrow(http.Response response) {
    final isJson = response.headers['content-type']?.contains('application/json') ?? false;
    final body = isJson && response.body.isNotEmpty ? jsonDecode(response.body) : null;

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    final detail = (body is Map && body['detail'] != null)
        ? body['detail'].toString()
        : 'Request failed with status ${response.statusCode}';
    final code = (body is Map) ? body['code'] as String? : null;

    throw ApiException(statusCode: response.statusCode, message: detail, code: code);
  }

  // ---------- Sessions ----------

  static Future<GameSession> createSession({
    required GameMode mode,
    required List<Player> players,
  }) async {
    final response = await _safeRequest(() => http.post(
          _u('/sessions/'),
          headers: _headers,
          body: jsonEncode({
            'mode': mode.apiValue,
            'players': players.map((p) => p.toCreateJson()).toList(),
          }),
        ));
    final data = _decodeOrThrow(response);
    return GameSession.fromJson(data as Map<String, dynamic>);
  }

  static Future<GameSession> getSession(String sessionId) async {
    final response = await _safeRequest(() => http.get(_u('/sessions/$sessionId/'), headers: _headers));
    final data = _decodeOrThrow(response);
    return GameSession.fromJson(data as Map<String, dynamic>);
  }

  /// Spins the bottle: backend randomly picks a target player, and (for
  /// one-to-one mode) a distinct random asker. Returns both the turn
  /// result and the updated session (with bumped times_picked / round).
  static Future<({TurnResult turn, GameSession session})> spin(String sessionId) async {
    final response =
        await _safeRequest(() => http.post(_u('/sessions/$sessionId/spin/'), headers: _headers));
    final data = _decodeOrThrow(response) as Map<String, dynamic>;
    final session = GameSession.fromJson(data['session'] as Map<String, dynamic>);
    final turn = TurnResult.fromJson(data['turn'] as Map<String, dynamic>, session.players);
    return (turn: turn, session: session);
  }

  // ---------- Questions ----------

  static Future<List<GameQuestion>> getQuestions({
    QuestionType? type,
    String? category,
  }) async {
    final query = <String, String>{};
    if (type != null) query['type'] = type.apiValue;
    if (category != null) query['category'] = category;

    final response = await _safeRequest(() => http.get(_u('/questions/', query), headers: _headers));
    final data = _decodeOrThrow(response);
    final results = (data is Map && data.containsKey('results')) ? data['results'] : data;
    return (results as List<dynamic>)
        .map((q) => GameQuestion.fromJson(q as Map<String, dynamic>))
        .toList();
  }

  static Future<({GameQuestion? truth, GameQuestion? dare})> randomPick({String? category}) async {
    final query = <String, String>{};
    if (category != null) query['category'] = category;
    final response =
        await _safeRequest(() => http.get(_u('/questions/random_pick/', query), headers: _headers));
    final data = _decodeOrThrow(response) as Map<String, dynamic>;
    return (
      truth: data['truth'] != null ? GameQuestion.fromJson(data['truth']) : null,
      dare: data['dare'] != null ? GameQuestion.fromJson(data['dare']) : null,
    );
  }

  // ---------- AI Suggestions ----------

  /// Requests fresh AI-generated truth/dare suggestions for the current
  /// turn. Throws ApiException with code == 'not_configured' if the
  /// server has no Mistral key set — callers should catch this and fall
  /// back to the static question bank gracefully.
  static Future<AiSuggestions> getAiSuggestions({
    required String sessionId,
    required String targetPlayerId,
    String? askerPlayerId,
    String? category,
    String? turnLogId,
  }) async {
    final response = await _safeRequest(() => http.post(
          _u('/ai/suggest/'),
          headers: _headers,
          body: jsonEncode({
            'session': sessionId,
            'target_player': targetPlayerId,
            if (askerPlayerId != null) 'asker_player': askerPlayerId,
            if (category != null) 'category': category,
            if (turnLogId != null) 'turn_log': turnLogId,
          }),
        ));
    final data = _decodeOrThrow(response);
    return AiSuggestions.fromJson(data as Map<String, dynamic>);
  }
}
