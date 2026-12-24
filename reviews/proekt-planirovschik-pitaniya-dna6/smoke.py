"""Local dev smoke only. No paid provider or external production requests."""
import json
import sys
import time
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

dest = Path(sys.argv[1])
commit = sys.argv[2]
started = int(sys.argv[3])
up_ended = int(sys.argv[4])
report = {
    "tag": "v1.0.0-course-final",
    "commit": commit,
    "timestamp": datetime.now(timezone.utc).isoformat(),
    "profile": "compose.dev.yml / HTTP mock / local PostgreSQL",
    "compose_up_seconds": up_ended - started,
    "checks": [],
}

def call(name, url, payload=None):
    before = time.perf_counter()
    request = urllib.request.Request(
        url,
        data=json.dumps(payload).encode() if payload is not None else None,
        headers={"Content-Type": "application/json"} if payload is not None else {},
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        raw = response.read()
        result = {"name": name, "http_status": response.status,
                  "seconds": time.perf_counter() - before}
    report["checks"].append(result)
    (dest / (name + ".body")).write_bytes(raw)
    return raw

try:
    call("health", "http://localhost:8000/health")
    call("frontend", "http://localhost:8080")
    call("traces", "http://localhost:9411/traces")
    call("metrics", "http://localhost:8000/metrics")
    payload = {
        "profile": {"height_cm": 178, "weight_kg": 78},
        "goal": "поддержание веса",
        "budget": {"amount": 3500, "currency": "RUB"},
        "days": 1, "restrictions": [], "excluded_products": ["арахис"],
        "pantry": [], "max_cook_time_min": 30,
    }
    plan = json.loads(call("generate", "http://localhost:8000/api/v1/ai/meal-plans", payload))
    assert len(plan["days"]) == 1
    assert plan["totals"]["cost"] <= 3500
    assert plan["validation"]["constraints_valid"] is True
    request_id = str(plan["request_id"])
    saved = json.loads(call("read", "http://localhost:8000/api/v1/meal-plans/" + request_id))
    assert str(saved["request_id"]) == request_id
    report["status"] = "passed"
except Exception as error:
    report["status"] = "failed"
    report["error"] = type(error).__name__ + ": " + str(error)
    raise
finally:
    report["time_to_end_of_smoke_seconds"] = time.time() - started
    (dest / "smoke.json").write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=2))
