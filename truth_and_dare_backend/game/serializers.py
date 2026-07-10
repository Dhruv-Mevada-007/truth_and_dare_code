from rest_framework import serializers
from .models import GameSession, Player, Question, TurnLog


class PlayerSerializer(serializers.ModelSerializer):
    class Meta:
        model = Player
        fields = [
            "id",
            "session",
            "name",
            "icon",
            "color_hex",
            "order_index",
            "times_picked",
            "created_at",
        ]
        read_only_fields = ["id", "times_picked", "created_at"]


class PlayerCreateSerializer(serializers.ModelSerializer):
    """Used for bulk player creation inside a session payload."""

    class Meta:
        model = Player
        fields = ["name", "icon", "color_hex", "order_index"]


class GameSessionSerializer(serializers.ModelSerializer):
    players = PlayerSerializer(many=True, read_only=True)

    class Meta:
        model = GameSession
        fields = [
            "id",
            "mode",
            "created_at",
            "last_active_at",
            "current_round",
            "players",
        ]
        read_only_fields = ["id", "created_at", "last_active_at", "current_round"]


class GameSessionCreateSerializer(serializers.ModelSerializer):
    players = PlayerCreateSerializer(many=True)

    class Meta:
        model = GameSession
        fields = ["mode", "players"]

    def create(self, validated_data):
        players_data = validated_data.pop("players")
        session = GameSession.objects.create(**validated_data)
        for idx, player_data in enumerate(players_data):
            player_data.setdefault("order_index", idx)
            Player.objects.create(session=session, **player_data)
        return session


class QuestionSerializer(serializers.ModelSerializer):
    class Meta:
        model = Question
        fields = ["id", "type", "category", "text", "intensity"]


class TurnLogSerializer(serializers.ModelSerializer):
    target_player_name = serializers.CharField(source="target_player.name", read_only=True)
    asker_player_name = serializers.CharField(
        source="asker_player.name", read_only=True, allow_null=True
    )

    class Meta:
        model = TurnLog
        fields = [
            "id",
            "session",
            "round_number",
            "target_player",
            "target_player_name",
            "asker_player",
            "asker_player_name",
            "chosen_type",
            "ai_suggestions",
            "created_at",
        ]
        read_only_fields = ["id", "created_at"]
