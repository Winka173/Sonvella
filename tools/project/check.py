"""Check the project checkpoint, exact source trace and local resource parity."""
import json
import hashlib
from pathlib import Path
import re
import sys
import unicodedata

from trace import ROOT, build

REQUIRED_DOCS = (
    "PRODUCT_SPEC", "MASTER_PLAN", "ARCHITECTURE", "IMPLEMENTATION_STATUS",
    "TASK_BACKLOG", "DECISION_LOG", "KNOWN_LIMITATIONS", "NEXT_ACTIONS",
    "AUDIO_PRODUCTION", "ASSET_REGISTRY", "LICENSE_POLICY", "DESIGN_SYSTEM",
    "MOTION_GUIDELINES", "TEST_REPORT", "RELEASE_CHECKLIST", "CONTEXT_INDEX",
    "AUDIO_ENGINE", "MUSIC_PRODUCTION", "ASSET_PIPELINE", "CONTENT_CATALOG",
    "SUBSCRIPTION_ARCHITECTURE", "PLATFORM_SUPPORT", "PERFORMANCE_REPORT",
    "REQUIREMENT_TRACEABILITY", "COMPETITOR_RESEARCH",
    "AUDIO_QUALITY_AUDIT", "AUDIO_QUALITY_STANDARD", "AUDIO_ENGINE_V2",
    "MUSIC_PRODUCTION_V2", "INSTRUMENT_LIBRARY_EVALUATION", "AI_AUDIO_MODEL_EVALUATION",
    "SPATIAL_AUDIO_ARCHITECTURE", "ACOUSTIC_SIMULATION", "INFINITE_MUSIC_V2",
    "AUDIO_BENCHMARK_REPORT", "AUDIO_LICENSE_REGISTRY", "AUDIO_PERFORMANCE_REPORT",
    "AUDIO_REVIEW_STATUS",
    "CONTENT_DELIVERY_ARCHITECTURE", "STORE_CONTENT_SETUP",
    "CONTENT_DELIVERY_TRACEABILITY", "CONTENT_TEST_REPORT",
    "PRIVACY_POLICY", "TERMS_OF_SERVICE",
)
PLACEHOLDER = re.compile(r"\{([A-Za-z][A-Za-z0-9_]*)\}")

def dictionary(pairs):
    output = {}
    for key, value in pairs:
        if key in output:
            raise ValueError(f"Duplicate translation key {key}")
        if not isinstance(value, str) or unicodedata.normalize("NFC", value) != value:
            raise ValueError(f"Expected NFC text for {key}")
        output[key] = value
    return output

def localization():
    total = 0
    for prefix in ("", "rituals_"):
        folder = ROOT / "assets/l10n"
        source, translated = [
            json.loads((folder / f"{prefix}{lang}.json").read_text(encoding="utf-8"),
                       object_pairs_hook=dictionary)
            for lang in ("en","vi")
        ]
        if source.keys() != translated.keys():
            raise ValueError(f"Locale keys differ for {prefix or 'shell'}")
        for key, text in source.items():
            if sorted(PLACEHOLDER.findall(text)) != sorted(PLACEHOLDER.findall(translated[key])):
                raise ValueError(f"Locale placeholders differ for {key}")
        total += len(source)
    return total

def check():
    audio_spec = ROOT / "SONVELLA_MASTER_PROMPT_2.md"
    if hashlib.sha256(audio_spec.read_bytes()).hexdigest() != "97201f85824d565b7676fd55744c1bae39b577e4224407d8513510dc26f71b0a":
        raise ValueError("Audio Quality Overhaul V2 source differs from its recorded hash.")
    missing = [f"docs/{name}.md" for name in REQUIRED_DOCS if not (ROOT/"docs"/f"{name}.md").is_file()]
    if missing: raise ValueError("Missing documents: " + ", ".join(missing))
    trace, count = build()
    if (ROOT/"docs/REQUIREMENT_TRACEABILITY.md").read_text(encoding="utf-8") != trace:
        raise ValueError("Trace is stale. Regenerate with tools/project/trace.py.")
    labels = localization()
    print(f"{count:,} trace records, {len(REQUIRED_DOCS)} documents and {labels} EN/VI translation pairs checked")

if __name__ == "__main__":
    try:
        check()
    except (OSError, ValueError) as exc:
        sys.exit(str(exc))
