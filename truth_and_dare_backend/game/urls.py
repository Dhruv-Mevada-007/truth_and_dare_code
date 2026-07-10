from django.urls import include, path
from rest_framework.routers import DefaultRouter

from .views import AISuggestionView, GameSessionViewSet, PlayerViewSet, QuestionViewSet

router = DefaultRouter()
router.register(r"sessions", GameSessionViewSet, basename="session")
router.register(r"players", PlayerViewSet, basename="player")
router.register(r"questions", QuestionViewSet, basename="question")

urlpatterns = [
    path("", include(router.urls)),
    path("ai/suggest/", AISuggestionView.as_view(), name="ai-suggest"),
]
