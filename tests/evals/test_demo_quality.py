"""Defensive checks of the local demonstration contract."""

import pytest
from fastapi.testclient import TestClient

from backend.app import main
from backend.app.model import DEFAULT_MODEL, generate_digest


@pytest.mark.parametrize(
    "topic",
    ["Обновления мобильных игр", "Обзор <demo> и события & турниры"],
)
def test_demo_treats_topic_as_text(topic, monkeypatch):
    monkeypatch.setenv("MODEL_NAME", DEFAULT_MODEL)
    result = generate_digest(topic)

    assert set(result) == {"model_name", "summary", "highlights"}
    assert result["model_name"] == DEFAULT_MODEL
    assert result["summary"].startswith(
        f"Демонстрационный дайджест по теме «{topic}»."
    )
    assert result["highlights"] == [
        f"Новости и тенденции по теме: {topic}",
        "Новые игровые обновления и возможности",
        "Предстоящие события мобильного гейминга",
    ]


@pytest.mark.parametrize("topic", [None, {"topic": "демо"}])
def test_api_rejects_non_text_topic(topic, monkeypatch):
    def unexpected_call(*args):
        pytest.fail("Запрос должен быть отклонён до обращения к модели и БД")

    monkeypatch.setattr(main, "generate_digest", unexpected_call)
    monkeypatch.setattr(main, "get_connection", unexpected_call)

    with TestClient(main.app) as client:
        response = client.post("/api/generate", json={"topic": topic})

    assert response.status_code == 422
    assert response.json()["detail"][0]["loc"] == ["body", "topic"]


def test_unapproved_model_configuration_is_rejected(monkeypatch):
    monkeypatch.setenv("MODEL_NAME", "unapproved-demo-model")

    with pytest.raises(ValueError, match="запрещена"):
        generate_digest("Обновления мобильных игр")
