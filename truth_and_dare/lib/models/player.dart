import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Maps a player's chosen icon key (stored server-side as a plain string)
/// to an actual FontAwesome icon for rendering.
const Map<String, IconData> playerIconMap = {
  'face_1': FontAwesomeIcons.faceSmile,
  'face_2': FontAwesomeIcons.faceGrinStars,
  'face_3': FontAwesomeIcons.faceGrinWide,
  'face_4': FontAwesomeIcons.faceLaughBeam,
  'cat': FontAwesomeIcons.cat,
  'fox': FontAwesomeIcons.paw,
  'star': FontAwesomeIcons.star,
  'flame': FontAwesomeIcons.fire,
  'crown': FontAwesomeIcons.crown,
  'ghost': FontAwesomeIcons.ghost,
  'alien': FontAwesomeIcons.userAstronaut,
  'heart': FontAwesomeIcons.heart,
};

const List<String> playerIconKeys = [
  'face_1',
  'face_2',
  'face_3',
  'face_4',
  'cat',
  'fox',
  'star',
  'flame',
  'crown',
  'ghost',
  'alien',
  'heart',
];

class Player {
  final String id;
  final String? sessionId;
  final String name;
  final String icon;
  final Color color;
  final int orderIndex;
  final int timesPicked;

  Player({
    required this.id,
    this.sessionId,
    required this.name,
    required this.icon,
    required this.color,
    this.orderIndex = 0,
    this.timesPicked = 0,
  });

  IconData get iconData => playerIconMap[icon] ?? FontAwesomeIcons.faceSmile;

  factory Player.fromJson(Map<String, dynamic> json) {
    return Player(
      id: json['id'] as String,
      sessionId: json['session'] as String?,
      name: json['name'] as String,
      icon: json['icon'] as String? ?? 'face_1',
      color: _colorFromHex(json['color_hex'] as String? ?? '#A855F7'),
      orderIndex: json['order_index'] as int? ?? 0,
      timesPicked: json['times_picked'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toCreateJson() => {
        'name': name,
        'icon': icon,
        'color_hex': colorToHex(color),
        'order_index': orderIndex,
      };

  Player copyWith({
    String? name,
    String? icon,
    Color? color,
    int? orderIndex,
    int? timesPicked,
  }) {
    return Player(
      id: id,
      sessionId: sessionId,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      orderIndex: orderIndex ?? this.orderIndex,
      timesPicked: timesPicked ?? this.timesPicked,
    );
  }

  static Color _colorFromHex(String hex) {
    var cleaned = hex.replaceFirst('#', '');
    if (cleaned.length == 6) cleaned = 'FF$cleaned';
    return Color(int.parse(cleaned, radix: 16));
  }
}

String colorToHex(Color color) {
  final r = (color.r * 255).round().clamp(0, 255);
  final g = (color.g * 255).round().clamp(0, 255);
  final b = (color.b * 255).round().clamp(0, 255);
  final hex = ((r << 16) | (g << 8) | b).toRadixString(16).padLeft(6, '0');
  return '#$hex'.toUpperCase();
}
