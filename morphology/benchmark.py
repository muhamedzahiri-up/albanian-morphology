"""Measure fresh local CLI processes, including imports, lookup and JSON decoding."""
import json
import platform
import subprocess
import sys
from statistics import median
from time import perf_counter

from .lexicon import ROOT

QUERIES = [
    ("analyze", "librat"), ("analyze", "e bukur"), ("analyze", "punon"),
    ("analyze", "vesh"), ("analyze", "gropat"), ("analyze", "erdha"),
    ("generate", "libër"), ("generate-adjective", "madh"), ("generate-verb", "punoj"),
]


def run():
    samples = []
    for action, word in QUERIES:
        times = []
        for _ in range(5):
            start = perf_counter()
            result = json.loads(subprocess.check_output([
                sys.executable, "-E", "-s", "-X", "utf8", "-m", "morphology.cli", action, word
            ], cwd=ROOT))
            times.append(round(1000 * (perf_counter() - start), 2))
            if result["source"] == "none" or not (result.get("forms") or result.get("readings")):
                raise ValueError(f"No output for {word}")
        samples.append(dict(action=action, input=word, runs_ms=times, median_ms=median(times)))
    return dict(system=platform.system(), machine=platform.machine(), python=platform.python_version(),
                median_ms=median(t for row in samples for t in row["runs_ms"]), queries=samples)


if __name__ == "__main__":
    report = run()
    (ROOT / "results/cli-timing.json").write_text(json.dumps(report, indent=2)+"\n")
    print(f'Median across 45 calls: {report["median_ms"]} ms')
