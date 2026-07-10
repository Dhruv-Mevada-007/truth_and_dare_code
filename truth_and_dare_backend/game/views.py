import random

from rest_framework import status, viewsets
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import GameSession, Player, Question, TurnLog
from .serializers import (
    GameSessionCreateSerializer,
    GameSessionSerializer,
    PlayerSerializer,
    QuestionSerializer,
    TurnLogSerializer,
)
from .mistral_client import (
    MistralNotConfigured,
    MistralRequestError,
    generate_suggestions,
)


class GameSessionViewSet(viewsets.ModelViewSet):
    """
    Create/read game sessions. Creation accepts a nested list of players
    so the Flutter app can set up everything in one request.
    """

    queryset = GameSession.objects.all()

    def get_serializer_class(self):
        if self.action == "create":
            return GameSessionCreateSerializer
        return GameSessionSerializer

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        session = serializer.save()
        output = GameSessionSerializer(session)
        return Response(output.data, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=["post"])
    def spin(self, request, pk=None):
        """
        Randomly picks a target player (the bottle's resting point), and,
        if mode is one_to_one, also randomly picks a distinct asker.
        Group mode has no asker (everyone asks together).
        Logs a TurnLog entry and returns it alongside the updated session.
        """
        session = self.get_object()
        players = list(session.players.all())
        if len(players) < 2:
            return Response(
                {"detail": "Need at least 2 players to spin."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        target = random.choice(players)
        asker = None
        if session.mode == "one_to_one":
            other_players = [p for p in players if p.id != target.id]
            asker = random.choice(other_players)

        target.times_picked += 1
        target.save(update_fields=["times_picked"])

        session.current_round += 1
        session.save(update_fields=["current_round"])

        turn = TurnLog.objects.create(
            session=session,
            round_number=session.current_round,
            target_player=target,
            asker_player=asker,
        )

        return Response(
            {
                "turn": TurnLogSerializer(turn).data,
                "session": GameSessionSerializer(session).data,
            },
            status=status.HTTP_200_OK,
        )

    @action(detail=True, methods=["get"])
    def turns(self, request, pk=None):
        session = self.get_object()
        logs = session.turns.all()[:20]
        return Response(TurnLogSerializer(logs, many=True).data)


class PlayerViewSet(viewsets.ModelViewSet):
    queryset = Player.objects.all()
    serializer_class = PlayerSerializer

    def get_queryset(self):
        qs = super().get_queryset()
        session_id = self.request.query_params.get("session")
        if session_id:
            qs = qs.filter(session_id=session_id)
        return qs


class QuestionViewSet(viewsets.ReadOnlyModelViewSet):
    """
    Browsable static question bank. Supports filtering by ?type=truth|dare
    and ?category=funny|deep|... for the in-app library section.
    """

    queryset = Question.objects.all()
    serializer_class = QuestionSerializer

    def get_queryset(self):
        qs = super().get_queryset()
        q_type = self.request.query_params.get("type")
        category = self.request.query_params.get("category")
        if q_type:
            qs = qs.filter(type=q_type)
        if category:
            qs = qs.filter(category=category)
        return qs

    @action(detail=False, methods=["get"])
    def random_pick(self, request):
        """Returns one random truth and one random dare, optionally scoped by category."""
        category = request.query_params.get("category")
        truth_qs = Question.objects.filter(type="truth")
        dare_qs = Question.objects.filter(type="dare")
        if category:
            truth_qs = truth_qs.filter(category=category)
            dare_qs = dare_qs.filter(category=category)

        truth = random.choice(list(truth_qs)) if truth_qs.exists() else None
        dare = random.choice(list(dare_qs)) if dare_qs.exists() else None

        return Response(
            {
                "truth": QuestionSerializer(truth).data if truth else None,
                "dare": QuestionSerializer(dare).data if dare else None,
            }
        )


class AISuggestionView(APIView):
    """
    POST /api/ai/suggest/
    Body: {
        "session": "<uuid>",
        "target_player": "<uuid>",
        "asker_player": "<uuid>"   // optional, for one_to_one mode
        "category": "funny"        // optional
        "turn_log": "<uuid>"       // optional, attaches result to a TurnLog
    }

    Calls Mistral to generate fresh truth/dare suggestions for the current
    turn. If the server has no API key configured, or the call fails,
    responds with a clear, structured error so the app can gracefully fall
    back to the static question bank instead of crashing the flow.
    """

    def post(self, request):
        session_id = request.data.get("session")
        target_id = request.data.get("target_player")
        asker_id = request.data.get("asker_player")
        category = request.data.get("category")
        turn_log_id = request.data.get("turn_log")

        if not session_id or not target_id:
            return Response(
                {"detail": "session and target_player are required."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            session = GameSession.objects.get(id=session_id)
            target = Player.objects.get(id=target_id, session=session)
        except (GameSession.DoesNotExist, Player.DoesNotExist):
            return Response({"detail": "Session or player not found."}, status=404)

        asker = None
        if asker_id:
            asker = Player.objects.filter(id=asker_id, session=session).first()

        recent_questions = list(
            TurnLog.objects.filter(session=session)
            .exclude(ai_suggestions={})
            .order_by("-created_at")[:5]
            .values_list("ai_suggestions", flat=True)
        )
        recent_flat = []
        for entry in recent_questions:
            recent_flat.extend(entry.get("truths", []))
            recent_flat.extend(entry.get("dares", []))

        try:
            suggestions = generate_suggestions(
                target_name=target.name,
                asker_name=asker.name if asker else None,
                mode=session.mode,
                category=category,
                recent_questions=recent_flat,
                round_number=session.current_round,
            )
        except MistralNotConfigured:
            return Response(
                {
                    "detail": "AI suggestions are not configured yet on the server.",
                    "code": "not_configured",
                },
                status=status.HTTP_503_SERVICE_UNAVAILABLE,
            )
        except MistralRequestError as exc:
            return Response(
                {"detail": f"AI suggestion request failed: {exc}", "code": "request_failed"},
                status=status.HTTP_502_BAD_GATEWAY,
            )

        if turn_log_id:
            TurnLog.objects.filter(id=turn_log_id, session=session).update(
                ai_suggestions=suggestions
            )

        return Response(suggestions, status=status.HTTP_200_OK)
