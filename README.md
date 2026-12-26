# Texas COVID-19 vaccination coverage: Bayesian spatiotemporal small-area analysis

By **Esad Kopru**, 2026. To cite or reuse this work, see [How to cite and reuse](#how-to-cite-and-reuse).

County-level analysis of first-dose COVID-19 vaccination among Texas residents aged 16 and over,
24 May 2021 to 9 May 2023, built from archived Texas DSHS records.

**[Open the interactive map](https://efkopru.github.io/texas-covid-coverage/)** to follow any county through time.

[![Three maps of Texas counties shaded by the share of residents aged 16 and over with a first dose on record, on 24 May 2021, 25 February 2022 and 9 May 2023. Coverage rises in every county. Sixteen counties, most of them along the Mexican border, are grey because their records exceed their population.](outputs/figures/fig02_recorded_coverage_maps.png)](https://efkopru.github.io/texas-covid-coverage/)

## Main findings

- **Coverage rose, and the gaps between counties widened.** Statewide, 52.5% of residents aged 16 and over had a first
  dose on record on 24 May 2021 and 82.3% on 9 May 2023. The distance between the 90th- and 10th-percentile county grew
  from 21.7 to 26.2 percentage points.
- **Most of that gap opened in the first three months of the rollout.** By the end of February 2021 it had reached about
  two thirds of its final size, on reconstructed figures.
- **Counties differed about threefold in uptake.** Rates were lowest in the Panhandle, the Rolling Plains and deep East
  Texas, and highest in the large metropolitan counties and South Texas.
- **Counties with more older adults fell behind once all adults were eligible.** This holds within each age band, and
  part of it goes with being thinly populated.
- **Counties with more recent cases had higher uptake.** The link with household income is weak.

These are associations between counties. They do not describe individuals, and they do not show why uptake differed.
Percentages divide by the population of July 2021; over that of May 2023, the 82.3% is 79.1%.

## Start here

1. [docs/00_summary.md](docs/00_summary.md): the summary report. Main findings, key numbers, how far the results
   can be trusted, and limitations, in a few pages (PDF copy: [docs/00_summary.pdf](docs/00_summary.pdf)).
2. [docs/01_source_inventory.md](docs/01_source_inventory.md): what each source contains, what was verified,
   and why the age group, time intervals and study period differ from the original proposal.
3. [docs/02_report.md](docs/02_report.md): methods, results, validation and limitations.
4. [docs/03_early_rollout.md](docs/03_early_rollout.md): an extension back to the first doses (14 December 2020 to
   24 May 2021). It rests on an explicit assumption about recipients who had no county on record, so it is kept
   apart from the main report.
5. [site/index.html](site/index.html): an interactive version of the results in one standalone file, also on the
   web at <https://efkopru.github.io/texas-covid-coverage/>.

## Reproducing the analysis

Requirements: R 4.6 (developed with 4.6.1 on Windows), internet access for steps 0 and 1. The setup has been run
on Windows only. Run every command from the project root.

```
Rscript --vanilla R/00_setup.R                 # packages into r-lib/ (R-INLA comes from its own repository)
Rscript --vanilla R/01_download_sources.R      # raw files + data/raw/MANIFEST.csv   (skips files already present)
```

The other steps run in numbered order, except steps 13-15 and 17, which run before steps 11 and 12.
[DETAILS.md](DETAILS.md#reproducing-the-analysis) lists every command, with timings and the Linux requirements.
The posterior draws (`outputs/models/samples_*.rds`, 340 MB) are attached to the release
[posterior-draws-v1](https://github.com/efkopru/texas-covid-coverage/releases/tag/posterior-draws-v1).

## How exactly results repeat

- The model fits do not repeat exactly. When step 18 fitted every model again on 24 December 2026 (R-INLA
  26.08.07), hazard ratios changed by at most 0.0005, county relative uptake by at most 1.1% (its interval bounds
  by at most 2.7%), and 31 of the 545 values that the scripts take from the models and the records came out
  differently, each by at most 8 units in its last printed digit. An earlier rerun, on 24 November 2026, gave
  differences of similar size (hazard ratios by at most 0.0013).
- Comparisons between models gave the same verdict in 120 of 126 cases in out-of-sample experiments A, B and C
  (124 in November) and in 16 of 20 in experiment D, the forecast of the next interval (12 in November). No ranking
  of the models should be read from experiment D.
- The published numbers are those of one run and are the reference. Anyone who fits the models again should expect
  differences of this size, and a different R-INLA version can be expected to differ at least as much.

## How to cite and reuse

Copyright © 2026 Esad Kopru. Please cite this work as:

> Kopru, E. (2026). *Texas COVID-19 vaccination coverage: Bayesian spatiotemporal small-area analysis*. <https://github.com/efkopru/texas-covid-coverage>

- **Text, figures, result tables and the website** are under the [Creative Commons Attribution 4.0 licence](https://creativecommons.org/licenses/by/4.0/)
  (CC BY 4.0). Anyone who shares or adapts any part must credit Esad Kopru, link to the source and to the licence, and say
  what was changed.
- **The code** is under the [Apache License 2.0](LICENSE-CODE). Copies must keep the copyright notice and the
  [NOTICE](NOTICE) file, which holds this reference.
- **The source records** in `data/raw/` belong to the agencies and publishers they came from. These licences do not
  cover them.

## Data licences and attribution

Texas DSHS, CDC and Census Bureau files are public U.S. or Texas government records. The daily copies of the DSHS
county sheet come from `github.com/rdmurphy/tx-covid-vaccine-data` (MIT licence, copy included in
`data/raw/dshs_vax_github/LICENSE`). Archived workbooks and DSHS news releases were retrieved from the Internet
Archive Wayback Machine.

## More detail

[DETAILS.md](DETAILS.md) has the full write-up: the project layout, what a copy from GitHub leaves out, the web
copy, every command with timings, and tracing a number to its source.
