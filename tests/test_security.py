from pathlib import Path


def test_search_sql_injection(client):
    # Création de deux tâches
    client.post("/tasks", json={"title": "Configurer la CI"})
    client.post("/tasks", json={"title": "Déployer en production"})

    # Tentative d'injection SQL
    response = client.get(
        "/tasks/search",
        query_string={"q": "%' OR 1=1 --"}
    )

    assert response.status_code == 200
    assert response.get_json() == []


def test_yaml_dangerous_content_rejected(client):
    payload = '!!python/object/apply:builtins.str ["test"]'

    response = client.post(
        "/tasks/import",
        data=payload,
        content_type="text/plain"
    )

    assert response.status_code == 400


def test_wsgi_server_configuration():
    project_root = Path(__file__).resolve().parents[1]
    wsgi_file = project_root / "wsgi.py"

    source = wsgi_file.read_text(encoding="utf-8")

    assert 'host="0.0.0.0"' not in source
    assert "debug=True" not in source
