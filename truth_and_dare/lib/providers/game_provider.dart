import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:uuid/uuid.dart';

import '../models/game_models.dart';
import '../models/player.dart';
import '../services/api_exception.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';

enum AiSuggestionStatus { idle, loading, ready, unavailable, error }

/// Drives the whole game lifecycle: setup (add players), session creation,
/// spinning, and per-turn AI suggestions. Kept as a single ChangeNotifier
/// so screens can listen to exactly the slice they need via Provider.
class GameProvider extends ChangeNotifier {
  static const _uuid = Uuid();

  // ----- Setup state (before the session is created) -----
  GameMode setupMode = GameMode.group;
  final List<Player> setupPlayers = [];

  // ----- Active session state -----
  GameSession? session;
  TurnResult? currentTurn;
  bool isSpinning = false;   // true while the API call is in flight
  bool isAnimating = false;  // true while the bottle animation plays
  bool isCreatingSession = false;
  String? sessionError;

  // ----- AI suggestion state for the current turn -----
  AiSuggestionStatus aiStatus = AiSuggestionStatus.idle;
  AiSuggestions? aiSuggestions;
  String? aiErrorMessage;
  String? selectedCategory; // optional category nudge for AI + static fallback

  bool get hasEnoughPlayers => setupPlayers.length >= 2;

  // ---------------- Setup phase ----------------

  void setMode(GameMode mode) {
    setupMode = mode;
    notifyListeners();
  }

  void addPlayer(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final color = AppColors.playerPalette[setupPlayers.length % AppColors.playerPalette.length];
    final icon = playerIconKeys[setupPlayers.length % playerIconKeys.length];
    setupPlayers.add(Player(
      id: _uuid.v4(),
      name: trimmed,
      icon: icon,
      color: color,
      orderIndex: setupPlayers.length,
    ));
    notifyListeners();
  }

  void removePlayer(String id) {
    setupPlayers.removeWhere((p) => p.id == id);
    for (var i = 0; i < setupPlayers.length; i++) {
      setupPlayers[i] = setupPlayers[i].copyWith(orderIndex: i);
    }
    notifyListeners();
  }

  void updatePlayer(String id, {String? name, String? icon, Color? color}) {
    final index = setupPlayers.indexWhere((p) => p.id == id);
    if (index == -1) return;
    setupPlayers[index] = setupPlayers[index].copyWith(
      name: name,
      icon: icon,
      color: color,
    );
    notifyListeners();
  }

  void reorderPlayers(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    final player = setupPlayers.removeAt(oldIndex);
    setupPlayers.insert(newIndex, player);
    for (var i = 0; i < setupPlayers.length; i++) {
      setupPlayers[i] = setupPlayers[i].copyWith(orderIndex: i);
    }
    notifyListeners();
  }

  // ---------------- Session lifecycle ----------------

  Future<bool> startGame() async {
    if (!hasEnoughPlayers) return false;
    isCreatingSession = true;
    sessionError = null;
    notifyListeners();

    try {
      session = await ApiService.createSession(mode: setupMode, players: setupPlayers);
      currentTurn = null;
      isCreatingSession = false;
      notifyListeners();
      return true;
    } catch (e) {
      sessionError = _friendlyError(e);
      isCreatingSession = false;
      notifyListeners();
      return false;
    }
  }

  void setAnimating(bool value) {
    isAnimating = value;
    notifyListeners();
  }

  Future<void> spinBottle() async {
    final activeSession = session;
    if (activeSession == null || isSpinning) return;

    isSpinning = true;
    sessionError = null;
    aiStatus = AiSuggestionStatus.idle;
    aiSuggestions = null;
    aiErrorMessage = null;
    notifyListeners();

    try {
      final result = await ApiService.spin(activeSession.id);
      session = result.session;
      currentTurn = result.turn;
    } catch (e) {
      sessionError = _friendlyError(e);
    } finally {
      isSpinning = false;
      notifyListeners();
    }
  }

  void setCategory(String? category) {
    selectedCategory = category;
    notifyListeners();
  }

  /// Calls the backend's Mistral proxy for fresh suggestions tailored to
  /// the current turn. On failure (not configured / request error /
  /// network issue) sets a clear status so the UI can show the static
  /// question bank as a graceful fallback instead of a dead end.
  Future<void> fetchAiSuggestions() async {
    final activeSession = session;
    final turn = currentTurn;
    if (activeSession == null || turn == null) return;

    aiStatus = AiSuggestionStatus.loading;
    aiErrorMessage = null;
    notifyListeners();

    try {
      final suggestions = await ApiService.getAiSuggestions(
        sessionId: activeSession.id,
        targetPlayerId: turn.target.id,
        askerPlayerId: turn.asker?.id,
        category: selectedCategory,
        turnLogId: turn.turnId,
      );
      aiSuggestions = suggestions;
      aiStatus = AiSuggestionStatus.ready;
    } on ApiException catch (e) {
      aiStatus = e.isAiNotConfigured ? AiSuggestionStatus.unavailable : AiSuggestionStatus.error;
      aiErrorMessage = e.message;
    } catch (e) {
      aiStatus = AiSuggestionStatus.error;
      aiErrorMessage = _friendlyError(e);
    } finally {
      notifyListeners();
    }
  }

  void endSession() {
    session = null;
    currentTurn = null;
    setupPlayers.clear();
    aiStatus = AiSuggestionStatus.idle;
    aiSuggestions = null;
    sessionError = null;
    notifyListeners();
  }

  String _friendlyError(Object e) {
    if (e is NetworkUnavailableException) {
      return e.message;
    }
    if (e is ApiException) {
      return e.message;
    }
    // Surface the real error instead of a generic message — this is what
    // makes "something went wrong" reports actually debuggable.
    return 'Unexpected error: $e';
  }
}
