# VoxBirch: Single-System De Novo Dataset

This workflow uses one receptor (1O86) and one DOCK6 process to seed de novo growth with up to 382 automatically selected fragments.

No user-specified anchor MOL2 file is used, and no separate calculation per anchor is launched.

## Configuration

All scientific, path, SLURM, and analysis settings are in `000.config.sh`.

The scientific input follows Vox_DN.in, with `dn_unique_anchors 382`.

## Prepare and submit

```bash
bash zzz.scripts/001.prepare.sh
bash zzz.scripts/003.submit.sh --dry-run
bash zzz.scripts/003.submit.sh
```

The preparation step validates the receptor, scoring files, libraries, executable, and fragment count.

DOCK6 internally sorts the candidate fragments and retains at most 382. If the libraries contain more than 382 fragments, the selected anchors are a subset.

The production job reserves one exclusive extended-40core node for seven days. SLURM --mem=0 grants access to all memory allocated on the node. DOCK6 remains one serial process; exclusive node allocation does not parallelize it.

## Monitoring

```bash
bash zzz.scripts/004.check.sh
```

A `.success` marker is written only after a zero-exit DOCK run with a nonempty completed MOL2.

DOCK appends to its output. Do not relaunch against an existing calculation directory.

## KDE analysis

```bash
bash zzz.scripts/006.submit_analysis.sh
```

The analysis writes:

- zzz.analysis/molecule_descriptors.csv
- zzz.analysis/summary.json
- zzz.analysis/plot/molecular_weight_KDE.png
- zzz.analysis/plot/grid_score_KDE.png
- zzz.analysis/plot/hms_score_KDE.png

Per-molecule values are extracted from the MOL2 comment records when available.

The KDE plots use reproducibly sampled values while processing the full molecule file without loading it all into memory.

If Grid or HMS score fields are absent, the analysis reports the missing fields instead of inventing values. A rescoring step may then be needed.

## Scientific considerations

A seven-day walltime does not guarantee completion of all 382 anchors.

In-run duplicate pruning does not guarantee global chemical uniqueness.

The HMS RMSD coefficient is a scoring parameter and does not enforce the proposed 5-6 Angstrom spatial-closeness criterion.
