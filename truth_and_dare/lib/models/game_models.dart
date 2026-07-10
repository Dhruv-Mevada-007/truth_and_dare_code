import 'player.dart';

enum GameMode { group, oneToOne }

extension GameModeX on GameMode {
  String get apiValue => this == GameMode.group ? 'group' : 'one_to_one';

  static GameMode fromApi(String value) {
    return value == 'one_to_one' ? GameMode.oneToOne : GameMode.group;
  }

  String get label => this == GameMode.group ? 'Group Play' : 'One-to-One';

  String get description => this == GameMode.group
      ? 'Everyone teams up to ask the chosen player'
      : 'A random player is picked to ask the question';
}

class GameSession {
  final String id;
  final GameMode mode;
  final int currentRound;
  final List<Player> players;

  GameSession({
    required this.id,
    required this.mode,
    required this.currentRound,
    required this.players,
  });

  factory GameSession.fromJson(Map<String, dynamic> json) {
    return GameSession(
      id: json['id'] as String,
      mode: GameModeX.fromApi(json['mode'] as String? ?? 'group'),
      currentRound: json['current_round'] as int? ?? 0,
      players: (json['players'] as List<dynamic>? ?? [])
          .map((p) => Player.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }

  GameSession copyWith({
    GameMode? mode,
    int? currentRound,
    List<Player>? players,
  }) {
    return GameSession(
      id: id,
      mode: mode ?? this.mode,
      currentRound: currentRound ?? this.currentRound,
      players: players ?? this.players,
    );
  }
}

class TurnResult {
  final String turnId;
  final Player target;
  final Player? asker;
  final int roundNumber;

  TurnResult({
    required this.turnId,
    required this.target,
    this.asker,
    required this.roundNumber,
  });

  factory TurnResult.fromJson(Map<String, dynamic> json, List<Player> players) {
    final targetId = json['target_player'] as String;
    final askerId = json['asker_player'] as String?;
    final target = players.firstWhere((p) => p.id == targetId);
    final asker = askerId == null
        ? null
        : players.firstWhere(
            (p) => p.id == askerId,
            orElse: () => target,
          );

    return TurnResult(
      turnId: json['id'] as String,
      target: target,
      asker: asker,
      roundNumber: json['round_number'] as int? ?? 0,
    );
  }
}

enum QuestionType { truth, dare }

extension QuestionTypeX on QuestionType {
  String get apiValue => this == QuestionType.truth ? 'truth' : 'dare';
  String get label => this == QuestionType.truth ? 'Truth' : 'Dare';
}

const List<String> questionCategories = [
  'funny',
  'deep',
  'spicy',
  'friendship',
  'embarrassing',
  'party',
  'couples',
  'random',
];

String categoryLabel(String key) {
  switch (key) {
    case 'funny':
      return 'Funny';
    case 'deep':
      return 'Deep';
    case 'spicy':
      return 'Spicy';
    case 'friendship':
      return 'Friendship';
    case 'embarrassing':
      return 'Embarrassing';
    case 'party':
      return 'Party';
    case 'couples':
      return 'Couples';
    case 'random':
      return 'Random';
    default:
      return key;
  }
}

class GameQuestion {
  final int id;
  final QuestionType type;
  final String category;
  final String text;
  final int intensity;

  GameQuestion({
    required this.id,
    required this.type,
    required this.category,
    required this.text,
    required this.intensity,
  });

  factory GameQuestion.fromJson(Map<String, dynamic> json) {
    return GameQuestion(
      id: json['id'] as int,
      type: (json['type'] as String) == 'truth' ? QuestionType.truth : QuestionType.dare,
      category: json['category'] as String,
      text: json['text'] as String,
      intensity: json['intensity'] as int? ?? 1,
    );
  }
}

class AiSuggestions {
  final List<String> truths;
  final List<String> dares;

  AiSuggestions({required this.truths, required this.dares});

  factory AiSuggestions.fromJson(Map<String, dynamic> json) {
    return AiSuggestions(
      truths: (json['truths'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      dares: (json['dares'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
    );
  }

  bool get isEmpty => truths.isEmpty && dares.isEmpty;
}
