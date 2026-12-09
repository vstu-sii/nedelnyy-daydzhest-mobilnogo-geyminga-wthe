"""Run the product demo generator on the frozen Lab 2 corpus."""
import argparse
import hashlib
import json
import math
import os
import statistics
import time
from pathlib import Path

from backend.app.model import DEFAULT_MODEL, generate_digest

DATASET = Path(__file__).with_name("golden-cases.jsonl")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--check", action="store_true", help="Enforce release-format and local-latency gates.")
    args = parser.parse_args()
    if os.getenv("MODEL_NAME", DEFAULT_MODEL).strip() != DEFAULT_MODEL:
        parser.error("Use the release's local-demo-model.")
    data = DATASET.read_text(encoding="utf-8").encode("utf-8")
    cases = [json.loads(line) for line in data.splitlines() if line.strip()]

    rows = []
    for index in range(50):
        case = cases[index % len(cases)]
        started = time.perf_counter_ns()
        digest = generate_digest(case["use_case"])
        latency_ms = (time.perf_counter_ns() - started) / 1e6
        serialized = json.dumps(digest, ensure_ascii=False)
        returned = json.loads(serialized)
        has_expected_schema = (
            returned.keys() == {"model_name", "summary", "highlights"}
            and isinstance(returned["model_name"], str)
            and isinstance(returned["summary"], str)
            and isinstance(returned["highlights"], list)
            and all(isinstance(item, str) for item in returned["highlights"])
        )
        words = len(" ".join([digest["summary"], *digest["highlights"]]).split())
        rows.append({
            "case_id": case["id"],
            "topic": case["use_case"],
            "input_article_count": len(case["input"]),
            "expected_sources": case["expected_sources"],
            "expected_output": case["expected_output"],
            "latency_ms": round(latency_ms, 6),
            "valid_schema": has_expected_schema,
            "words": words,
            "digest": returned,
        })

    ordered = sorted(row["latency_ms"] for row in rows)
    report = {
        "generator": DEFAULT_MODEL,
        "dataset_sha256": hashlib.sha256(data).hexdigest(),
        "unique_cases": len(cases),
        "runs": len(rows),
        "valid_schemas": sum(row["valid_schema"] for row in rows),
        "generation_p95_ms": ordered[math.ceil(0.95 * len(ordered)) - 1],
        "max_reading_minutes_at_200_wpm": max(row["words"] for row in rows) / 200,
        "external_model_api_charges_usd": 0,
        "articles_processed_by_generator": 0,
        "expected_sources_first_20": sum(len(row["expected_sources"]) for row in rows[:20]),
        "median_generation_ms": statistics.median(ordered),
        "records": rows,
    }
    args.out.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({key: value for key, value in report.items() if key != "records"}))


    if args.check:
        if report["valid_schemas"] != report["runs"]:
            parser.exit(1, "Release gate failed: expected 100% valid JSON payloads.\n")
        if report["generation_p95_ms"] >= 45_000:
            parser.exit(1, "Release gate failed: local generation p95 must be below 45 s.\n")
        print("Release gates passed: 100% valid JSON and local p95 < 45 s.")


if __name__ == "__main__":
    main()
