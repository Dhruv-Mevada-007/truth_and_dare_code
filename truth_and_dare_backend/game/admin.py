from django.contrib import admin

from .models import GameSession, Player, Question, TurnLog


@admin.register(GameSession)
class GameSessionAdmin(admin.ModelAdmin):
    list_display = ("id", "mode", "current_round", "created_at")
    list_filter = ("mode",)


@admin.register(Player)
class PlayerAdmin(admin.ModelAdmin):
    list_display = ("name", "session", "icon", "color_hex", "times_picked")
    list_filter = ("icon",)


@admin.register(Question)
class QuestionAdmin(admin.ModelAdmin):
    list_display = ("type", "category", "intensity", "text")
    list_filter = ("type", "category", "intensity")
    search_fields = ("text",)


@admin.register(TurnLog)
class TurnLogAdmin(admin.ModelAdmin):
    list_display = ("session", "round_number", "target_player", "asker_player", "created_at")
    list_filter = ("session",)
