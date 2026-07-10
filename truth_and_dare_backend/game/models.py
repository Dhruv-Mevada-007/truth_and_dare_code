import uuid
from django.db import models


class GameSession(models.Model):
    """A single play session of Truth & Dare."""

    MODE_CHOICES = [
        ("group", "Group"),
        ("one_to_one", "One to One"),
    ]

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    mode = models.CharField(max_length=20, choices=MODE_CHOICES, default="group")
    created_at = models.DateTimeField(auto_now_add=True)
    last_active_at = models.DateTimeField(auto_now=True)
    current_round = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return f"Session {self.id} ({self.mode})"


class Player(models.Model):
    """A player belonging to a game session."""

    ICON_CHOICES = [
        ("face_1", "Face 1"),
        ("face_2", "Face 2"),
        ("face_3", "Face 3"),
        ("face_4", "Face 4"),
        ("cat", "Cat"),
        ("fox", "Fox"),
        ("star", "Star"),
        ("flame", "Flame"),
        ("crown", "Crown"),
        ("ghost", "Ghost"),
        ("alien", "Alien"),
        ("heart", "Heart"),
    ]

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    session = models.ForeignKey(GameSession, related_name="players", on_delete=models.CASCADE)
    name = models.CharField(max_length=50)
    icon = models.CharField(max_length=20, choices=ICON_CHOICES, default="face_1")
    color_hex = models.CharField(max_length=9, default="#A855F7")  # supports alpha (#AARRGGBB) too
    order_index = models.PositiveIntegerField(default=0)
    times_picked = models.PositiveIntegerField(default=0)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["order_index"]

    def __str__(self):
        return self.name


class Question(models.Model):
    """Static question bank entry (Truth or Dare), browsable by category."""

    TYPE_CHOICES = [
        ("truth", "Truth"),
        ("dare", "Dare"),
    ]
    CATEGORY_CHOICES = [
        ("funny", "Funny"),
        ("deep", "Deep"),
        ("spicy", "Spicy"),
        ("friendship", "Friendship"),
        ("embarrassing", "Embarrassing"),
        ("party", "Party"),
        ("couples", "Couples"),
        ("random", "Random"),
    ]

    type = models.CharField(max_length=10, choices=TYPE_CHOICES)
    category = models.CharField(max_length=20, choices=CATEGORY_CHOICES)
    text = models.TextField()
    intensity = models.PositiveSmallIntegerField(default=1)  # 1=mild, 2=medium, 3=wild

    class Meta:
        indexes = [
            models.Index(fields=["type", "category"]),
        ]

    def __str__(self):
        return f"[{self.type}/{self.category}] {self.text[:40]}"


class TurnLog(models.Model):
    """Record of a single turn in a session, including AI-generated suggestions."""

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    session = models.ForeignKey(GameSession, related_name="turns", on_delete=models.CASCADE)
    round_number = models.PositiveIntegerField()
    target_player = models.ForeignKey(
        Player, related_name="turns_as_target", on_delete=models.CASCADE
    )
    asker_player = models.ForeignKey(
        Player, related_name="turns_as_asker", on_delete=models.SET_NULL, null=True, blank=True
    )
    chosen_type = models.CharField(max_length=10, choices=Question.TYPE_CHOICES, null=True, blank=True)
    ai_suggestions = models.JSONField(default=dict, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return f"Turn {self.round_number} -> {self.target_player.name}"
