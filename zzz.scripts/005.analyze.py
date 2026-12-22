#!/usr/bin/env python3
"""Extract DOCK6 MOL2 scores and generate KDE plots."""
import csv
import json
import math
import os
from pathlib import Path
import random
import re
import sys

FIELDS = ("molecular_weight", "grid_score", "hms_score")

ALIASES = {
    "molecular_weight": "molecular_weight",
    "grid_score": "grid_score",
    "descriptor_grid_score": "grid_score",
    "hms_score": "hms_score",
    "descriptor_hms_score": "hms_score",
    "hungarian_matching_similarity_score": "hms_score",
    "hungarian_matching_score": "hms_score",
    "hungarian_score": "hms_score",
}

TAG = re.compile(r"^\s*#+\s*([^:]+):\s*([^\s]+)")

class Statistic:
    def __init__(self, sample_size, seed):
        self.count = 0
        self.mean = 0.0
        self.m2 = 0.0
        self.minimum = float("inf")
        self.maximum = float("-inf")
        self.sample = []
        self.sample_size = sample_size
        self.rng = random.Random(seed)

    def update(self, value):
        self.count += 1
        delta = value - self.mean
        self.mean += delta / self.count
        self.m2 += delta * (value - self.mean)
        self.minimum = min(self.minimum, value)
        self.maximum = max(self.maximum, value)

        if len(self.sample) < self.sample_size:
            self.sample.append(value)
        else:
            index = self.rng.randrange(self.count)
            if index < self.sample_size:
                self.sample[index] = value

    def report(self, total):
        return {
            "count": self.count,
            "missing": total - self.count,
            "mean": self.mean if self.count else None,
            "sd": math.sqrt(
                self.m2 / (self.count - 1)
            ) if self.count > 1 else None,
            "min": self.minimum if self.count else None,
            "max": self.maximum if self.count else None,
            "kde_sample_count": len(self.sample),
        }

def main():
    run = Path(os.environ["RUN_DIR"])
    source = Path(os.environ["FINAL_MOL2"])

    if not (run / ".success").is_file():
        raise RuntimeError(
            "DOCK job is not marked successful; refusing partial analysis"
        )

    if not source.is_file():
        raise RuntimeError(f"Missing MOL2: {source}")

    out = Path(os.environ["ANALYSIS_DIR"])
    plots = Path(os.environ["PLOT_DIR"])
    out.mkdir(parents=True, exist_ok=True)
    plots.mkdir(parents=True, exist_ok=True)

    sample_size = int(os.environ["KDE_SAMPLE_SIZE"])
    seed = int(os.environ["KDE_RANDOM_SEED"])

    stats = {
        name: Statistic(sample_size, seed + i)
        for i, name in enumerate(FIELDS)
    }

    observations = {}
    total = 0
    labels_seen = set()

    csv_file = out / "molecule_descriptors.csv"

    with source.open(errors="replace") as stream, \
         csv_file.open("w", newline="") as handle:

        writer = csv.writer(handle)
        writer.writerow(("molecule_index", *FIELDS))

        for line in stream:
            if line.startswith("@<TRIPOS>MOLECULE"):
                total += 1
                row = [
                    observations.get(name)
                    for name in FIELDS
                ]

                writer.writerow([
                    total,
                    *(v if v is not None else "" for v in row)
                ])

                for name, value in zip(FIELDS, row):
                    if value is not None:
                        stats[name].update(value)

                observations = {}

            elif line.lstrip().startswith("#"):
                match = TAG.match(line)

                if match:
                    label, raw = match.groups()
                    normalized = re.sub(
                        r"[^a-z0-9]+", "_", label.lower()
                    ).strip("_")

                    labels_seen.add(normalized)
                    field = ALIASES.get(normalized)

                    if field:
                        try:
                            number = float(raw)
                        except ValueError:
                            continue

                        if math.isfinite(number):
                            observations[field] = number

    summary = {
        "source": str(source),
        "total_molecules": total,
        "properties": {
            name: stat.report(total)
            for name, stat in stats.items()
        },
        "detected_comment_labels": sorted(labels_seen),
    }

    (out / "summary.json").write_text(
        json.dumps(summary, indent=2) + "\n"
    )

    print(f"Molecules: {total:,}")

    for name in FIELDS:
        print(f"{name}: {stats[name].count:,} / {total:,}")

    if total == 0:
        raise RuntimeError("No molecule markers in MOL2")

    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    import numpy as np
    from scipy.stats import gaussian_kde

    plot_specs = {
        "molecular_weight": (
            "Molecular weight", "Molecular weight (Da)"
        ),
        "grid_score": ("Grid score", "Grid score"),
        "hms_score": ("HMS score", "HMS score"),
    }

    missing = []

    for name in FIELDS:
        stat = stats[name]

        if stat.count < 2 or stat.minimum == stat.maximum:
            print(f"Cannot plot {name}: missing or constant scores")
            missing.append(name)
            continue

        values = np.array(stat.sample, dtype=float)
        density = gaussian_kde(values)
        points = np.linspace(
            stat.minimum, stat.maximum, 500
        )

        fig, ax = plt.subplots(figsize=(8, 5))
        ax.plot(points, density(points), linewidth=2)
        ax.set(
            title=f"{plot_specs[name][0]} (n={stat.count:,})",
            xlabel=plot_specs[name][1],
            ylabel="Probability density",
        )

        fig.tight_layout()
        destination = plots / f"{name}_KDE.png"
        fig.savefig(destination, dpi=220)
        plt.close(fig)

        print(f"Saved {destination}")

    if missing:
        raise RuntimeError(
            "Requested scores are absent or nonvariable: "
            + ", ".join(missing)
            + ". Inspect detected_comment_labels in summary.json. "
            + "A dedicated rescoring step may be necessary."
        )

if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError, ValueError, ImportError) as exc:
        sys.exit(f"ERROR: {exc}")
