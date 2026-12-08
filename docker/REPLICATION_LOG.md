---
venue: ICRA
year: 2017
repo: siam1251__Fast-SeqSLAM
url: https://github.com/siam1251/Fast-SeqSLAM
commit: dab3165
paper: "Fast-SeqSLAM: A fast appearance based place recognition algorithm"
languages: MATLAB, C++ (FLANN MEX)
ros: none
upstream_docker: none
replication_files: CLAUDE.md, Dockerfile, .dockerignore, docker/run_demo.sh, docker/get_nordland.sh, docker/octave/{run_method,pr_metrics}.m, docker/octave_shims/{extractHOGFeatures,table,table2array,height,imresize,matlabpool}.m
base_image: gnuoctave/octave:9.4.0
gpu_required: "no"
data: downloaded Nordland 64x32 grayscale 1 fps (467 MB tar; spring + winter used)
demo: "Headless Octave: Fast-SeqSLAM (repo code) vs original OpenSeqSLAM on Nordland spring->winter (3570 places, ds=50, N=100), timing sweep at 893/1785 places, Fast-SeqSLAM alone at 7140 (paper setting) and 17850 places; PR metrics vs frame-aligned ground truth"
run_command: "docker build --progress=plain -t osrr/siam1251__fast-seqslam:demo . && docker run --rm --cpus=3 -v <data>/64x32-grayscale-1fps:/data/nordland:ro osrr/siam1251__fast-seqslam:demo"
result: success
result_detail: "Nordland 3570 places: Fast-SeqSLAM AUC 0.918 / R@P99 0.896 in 105 s vs OpenSeqSLAM AUC 0.906 / R@P99 0.890 in 376 s (x3.6); paper setting 7140 places: Fast R@P100 0.908 / R@P99 0.942 in 195 s vs OpenSeqSLAM 0.897 / 0.932 in 2233 s (x11.4; authors' curves Fast 0.920/0.948, SeqSLAM 0.884/0.910); Fast slower than SeqSLAM below ~2000 places (authors' MATLAB data: crossover ~5000); RESULT PASS"
fixes: GNU Octave 9.4 + Forge image instead of MATLAB; FLANN MEX rebuilt for Octave against libflann 1.9 (repo ships only .mexa64/.mexw32); shims for extractHOGFeatures (re-implemented), table/table2array/height, imresize lanczos3, matlabpool; params.K and params.target_precision used but never defined (set K=N, 0.9); demo.m needs UofA data outside the repo (Google Drive) -> Nordland driver written; baseline OpenSeqSLAM cloned at 1ff633b
image_size: 4.57 GB
build_minutes: 2
work_minutes: 75
date: "2026-12-08"
---

## Summary

Fast-SeqSLAM replaces SeqSLAM's full O(n^2) image difference matrix with HOG descriptors and a
FLANN kd-tree approximate-nearest-neighbour (ANN) search, so only N neighbours per query get real
distances. Sequence search is then run only from the best K candidates of each column. The MATLAB
code runs unmodified in GNU Octave 9.4. Six small shims stand in for MATLAB toolbox functions, and
the FLANN MEX is rebuilt from the bundled source. Two parameters that the code reads but never
defines (`params.K`, `params.target_precision`) are set by the driver.

The repo's own demo needs the UofA dataset, which is only on Google Drive and is not used here.
Both methods were run instead on Nordland 64x32 spring->winter, which is the paper's main
dataset. The baseline is the original OpenSeqSLAM (Sünderhauf 2013), cloned from the OpenSLAM-org
GitHub mirror. Results:

- **Accuracy similar to SeqSLAM:** yes. At 3570 places, Fast-SeqSLAM has AUC 0.918 and R@P99
  0.896; OpenSeqSLAM has 0.906 and 0.890. At the paper's setting (7140 places, ds=100, N=100),
  Fast-SeqSLAM reaches R@P100 0.908 and R@P99 0.942; OpenSeqSLAM reaches 0.897 and 0.932. The
  authors' Nordland curves shipped in the repo
  (`graphs/prcurves/nordland/no_mutual_prcurve_..._N100.mat`) give 0.920 and 0.948 for
  Fast-SeqSLAM and 0.884 and 0.910 for SeqSLAM. Both runs put Fast-SeqSLAM slightly ahead.
- **Much lower runtime:** yes for large maps. At 3570 places it is 3.6x faster (105 s vs
  376 s), and at 7140 places it is 11.4x faster (195 s vs 2233 s). The difference-matrix step is
  35x faster at 3570 places (2 s vs 70 s) and 200x faster at 7140 (2.7 s vs 536 s). Below about 2000 places it is
  slower than SeqSLAM. The authors' own timing tables in `graphs/time/` show the same crossover.
  Fast-SeqSLAM ran 17850 places in 628 s.

## Repository

- Last code change in July/August 2017. Since then there is only a README typo fix (Jan 2019) and
  a GitHub "hello world" CI workflow (Nov 2019).
- `fast_seqSlam/` holds the algorithm, a modified OpenSeqSLAM: `openSeqSLAM.m` calls
  `doPreprocessing`, then `doDifferenceMatrix_noMutualConstraint`, then `doFindMatchesModified`.
  The folder also holds many backup copies (`b_*`, `back_*`, `previous stable_*`, `CMakeFiles/`).
- `flann/` (duplicated in `fast_seqSlam/flann/`) has the FLANN 1.8 MATLAB bindings: the
  `nearest_neighbors.cpp` source plus MATLAB binaries for Linux and Win32.
- `demo/demo.m` and `demo/defaultParameters.m` run on the UofA day/evening dataset. The demo
  expects it at `../../datasets/UofA_dataset/...`, which is outside the repo; the data are on
  Google Drive.
- `dataset/nordland/getDataset.sh` points to the Nordland 64x32 URL, which still works (HTTP 301
  to https).
- `graphs/` holds the plotting scripts plus the saved PR curves and timing tables behind the
  paper's figures. They are used below as the paper's numbers, because the paper PDF (IEEE) was
  not available offline.
- No C++ implementation of the algorithm exists. The only C++ is the FLANN MEX gateway, which was
  built.

## Steps

1. Read the code and the brief. Found the MATLAB-only dependencies: `extractHOGFeatures`
   (Computer Vision Toolbox), `imresize(...,'lanczos3')`, `rgb2gray`, `table`/`table2array`/
   `height`, `parfor`/`matlabpool` (OpenSeqSLAM), and the FLANN MEX.
2. Found that `doFindMatchesModified` reads `params.K` and the difference matrix reads
   `params.target_precision`. Neither is set anywhere, in any commit (`git grep` over all
   revisions). The driver sets `K = N` and `target_precision = 0.9`. The second has no effect for
   `algorithm='kdtree'`, and 0.9 is FLANN's default; the timing file names `8_8_.9_32_32` suggest
   the authors used 0.9.
3. `Dockerfile` setup:
   - Base `gnuoctave/octave:9.4.0` + `pkg install -forge image` + `libflann-dev` (1.9.2,
     Ubuntu 24.04).
   - `mkoctfile --mex flann/nearest_neighbors.cpp -lflann` compiled cleanly on the first try.
   - The original OpenSeqSLAM is cloned from `github.com/OpenSLAM-org/openslam_openseqslam` and
     pinned at `1ff633b`.
   - The build took about 2 min.
4. Shims (`docker/octave_shims/`):
   - `extractHOGFeatures` is a new implementation with MATLAB's defaults: 2x2 blocks, 1-cell
     overlap, 9 unsigned bins, trilinear voting, L2-Hys. For 32x32 images with 8x8 cells it gives
     324-D vectors.
   - `table` is a plain matrix; `table2array` and `height` follow from that.
   - `imresize` adds lanczos3, copied from the OpenSeqSLAM2 replication.
   - `matlabpool` is a no-op, so `parfor` runs serially.
5. The Nordland 64x32 PNGs are stored as RGB, so `DO_GRAYLEVEL` stays at 1. Calling the repo's
   `demo/` with `addpath` would shadow Octave's `demo`, so `defaultParameters` is loaded with a
   `cd`.
6. Smoke test on 357 places (skip 100, ds=10): both pipelines ran. Fast-SeqSLAM gave AUC
   0.94–0.97 across runs (FLANN's randomised kd-trees are not seeded), and OpenSeqSLAM gave 0.72.
7. Full demo (`docker run ... :demo`, `--cpus=3`). Host load average was 6.8 at the start and
   about 4.4 at the end (other replications were running in parallel). The container used 1 core
   (Octave is single-threaded here).
8. Extra run for a direct comparison at the paper's setting: OpenSeqSLAM at 7140 places, ds=100.
   Command: `run_method('seqslam',...,5,35700,100,100,...)`. It took 37 min. Host load average
   was about 1.6 at the start and about 1.0 at the end.

## Result

Default demo output (`docker run --rm --cpus=3 -v <data>:/data/nordland:ro osrr/siam1251__fast-seqslam:demo`):

```
[demo] host load: 6.83 6.63 5.38 8/1004 8  nproc(visible)=3
[demo] === main comparison: every 10th frame, ds=50, N=100 ===
[result] method=fast n=3570 ds=50 N=100 total_s=105.0 prep_s=31.9 diff_s=2.0 contrast_s=0.0 match_s=71.0 acc=0.918 R@P100=0.795 R@P99=0.896 R@P95=0.918 AUC=0.918
[result] method=seqslam n=3570 ds=50 N=100 total_s=375.7 prep_s=48.4 diff_s=70.3 contrast_s=1.6 match_s=255.5 acc=0.906 R@P100=0.860 R@P99=0.890 R@P95=0.904 AUC=0.906
[demo] === scaling: every 40th frame, ds=12 ===
[result] method=fast n=893 ds=12 N=100 total_s=56.9 prep_s=6.7 diff_s=1.7 contrast_s=0.0 match_s=48.6 acc=0.915 R@P100=0.704 R@P99=0.865 R@P95=0.906 AUC=0.913
[result] method=seqslam n=893 ds=12 N=100 total_s=25.4 prep_s=11.8 diff_s=4.7 contrast_s=0.2 match_s=8.7 acc=0.644 R@P100=0.534 R@P99=0.574 R@P95=0.592 AUC=0.634
[demo] === scaling: every 20th frame, ds=25 ===
[result] method=fast n=1785 ds=25 N=100 total_s=101.2 prep_s=14.3 diff_s=1.7 contrast_s=0.0 match_s=85.3 acc=0.922 R@P100=0.855 R@P99=0.897 R@P95=0.921 AUC=0.921
[result] method=seqslam n=1785 ds=25 N=100 total_s=82.2 prep_s=24.0 diff_s=17.3 contrast_s=0.6 match_s=40.4 acc=0.793 R@P100=0.714 R@P99=0.745 R@P95=0.770 AUC=0.789
[demo] === Fast-SeqSLAM only: every 5th frame, ds=100 ===
[result] method=fast n=7140 ds=100 N=100 total_s=195.3 prep_s=74.7 diff_s=2.7 contrast_s=0.0 match_s=117.9 acc=0.947 R@P100=0.908 R@P99=0.942 R@P95=0.947 AUC=0.947
[demo] === Fast-SeqSLAM only: every 2th frame, ds=100 ===
[result] method=fast n=17850 ds=100 N=100 total_s=628.4 prep_s=288.2 diff_s=7.5 contrast_s=0.0 match_s=332.7 acc=0.856 R@P100=0.707 R@P99=0.819 R@P95=0.845 AUC=0.855
[demo] main n=3570: Fast-SeqSLAM AUC=0.918 R@P100=0.795 R@P99=0.896 time=105.0s | SeqSLAM AUC=0.906 R@P100=0.860 R@P99=0.890 time=375.7s | speed-up x3.58
[demo] RESULT: PASS (AUC diff +0.012, speed-up x3.58)
```

Extra paper-setting baseline run (OpenSeqSLAM, 7140 places, ds=100):

```
[result] method=seqslam n=7140 ds=100 N=100 total_s=2233.3 prep_s=87.3 diff_s=536.3 contrast_s=4.5 match_s=1605.2 acc=0.938 R@P100=0.897 R@P99=0.932 R@P95=0.938 AUC=0.938
```

How the metrics are defined:

- Ground truth: query i ↔ reference i. A match counts as correct if it is within fewer than 4
  frames, the same rule as the repo's `showPrecisionCurve` (`range = 4`).
- Recall is TP divided by all queries.
- Scores are SeqSLAM's min/second-min ratio, swept as a threshold.
- `acc` is the fraction of queries whose best match is correct.
- `R@P100`/`R@P99` is the highest recall reached at 100% / 99% precision.
- Times are Octave wall-clock times in seconds.

### Comparison with the paper (numbers from the repo's `graphs/` data used for the paper figures)

| Nordland spring→winter, 7140 places, ds=100 | R@P100 | R@P99 | R@P95 | AUC |
|---|---|---|---|---|
| Paper, Fast-SeqSLAM HOG, N=100 (`no_mutual_prcurve_nordland_ds100_..._N100.mat`) | 0.920 | 0.948 | 0.996 | 0.998 |
| Paper, SeqSLAM (`prcurve_nordland_ds100_..._Contrast1.mat`) | 0.884 | 0.910 | 0.955 | 0.995 |
| **This run, Fast-SeqSLAM** (Octave, HOG shim) | 0.908 | 0.942 | 0.947 | 0.947 |
| **This run, OpenSeqSLAM** | 0.897 | 0.932 | 0.938 | 0.938 |

The authors' curves define recall differently: their precision never drops below 0.91–0.95, and
their AUC is close to 1. AUC values in the two halves of the table are therefore not directly
comparable; the high-precision recall values are.

Runtime. The paper's Fig. "execution time" comes from `graphs/time/{ANN,original}8_8_.9_32_32.1-10.txt`,
summed as in `graphs/execution_time.m`:

| Places | Paper Fast-SeqSLAM (MATLAB) | Paper SeqSLAM (MATLAB) | This run Fast (Octave) | This run OpenSeqSLAM (Octave) |
|---|---|---|---|---|
| 3570 | 300 s | 123 s | 105 s | 376 s |
| 7140 | 288 s | 579 s | 195 s | 2233 s (x11.4 slower than Fast) |
| 17850 | 711 s | 5201 s | 628 s | not run (extrapolated about 9000 s) |
| 35700 | 2411 s | 64633 s | not run | not run |

Both runs show the same shape: Fast-SeqSLAM's time grows almost linearly with the number of
places, while SeqSLAM grows quadratically. The crossover point differs. Here the speed-up already
appears at 3570 places: our kd-tree index (FLANN 1.9, 4 trees) builds in about 2 s, while the
authors' ANN step took 150–900 s. Also, Octave's interpreted per-row loop in OpenSeqSLAM's
`findSingleMatch` is slow. Host load averages during the timed runs were about 4–7 on a shared
machine, with each container capped at 3 CPUs and Octave using one core.

## How to reproduce

```
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/siam1251__Fast-SeqSLAM.git
cd siam1251__Fast-SeqSLAM
docker build --progress=plain -t osrr/siam1251__fast-seqslam:demo .
docker/get_nordland.sh <data>            # 467 MB -> <data>/64x32-grayscale-1fps/{spring,winter,...}
docker run --rm --cpus=3 --name osrr_fastseqslam \
    -v <data>/64x32-grayscale-1fps:/data/nordland:ro -v $PWD/out:/out \
    osrr/siam1251__fast-seqslam:demo      # ~30 min; ends with "[demo] RESULT: PASS|FAIL"
# single run of either method (method, data dir, image skip, last index, ds, N, outdir):
docker run --rm --cpus=3 -v <data>/64x32-grayscale-1fps:/data/nordland:ro osrr/siam1251__fast-seqslam:demo \
    octave-cli -q --path /opt/fast-seqslam/docker/octave \
    --eval "run_method('seqslam','/data/nordland',5,35700,100,100,'/tmp/o')"
```

Without the `-v` data mount, the container downloads Nordland itself. The quick options are
`DEMO_SCALING=""` and `DEMO_FAST_ONLY=""`; with both empty only the main comparison runs (about 8
min).

## Limitations / notes

- No MATLAB was used. The HOG shim is a new implementation and is not bit-identical to MATLAB's
  `extractHOGFeatures`; `imresize` lanczos3 is also a shim. The Fast-SeqSLAM numbers therefore
  differ slightly from what MATLAB would give.
- FLANN's kd-trees are randomised and the MEX does not expose a seed, so Fast-SeqSLAM results vary
  by about ±0.02 recall between runs. In the 357-place smoke test, AUC was 0.941 in one run and
  0.966 in the next.
- The repo's own demo (UofA day/evening) was not run: the data are on Google Drive and, by
  default, outside the repo. Gardens Point was not run either. Only Nordland (the paper's main
  large-scale experiment) was replicated.
- `params.K` is not defined anywhere. K=N=100 was chosen, which gives the best match to the
  authors' Nordland curve. The paper's exact K is unknown.
- The variant with the mutual-NN constraint (`doDifferenceMatrix.m`) needs `intersect` on tables.
  The table shim does not support it, but the pipeline does not call it (`openSeqSLAM.m` uses
  `_noMutualConstraint`, which matches the "Fast-SeqSLAM with HOG" curve in the paper figure).
- Fast-SeqSLAM still stores the dense n×n matrix: 11.6 GB RSS at 17850 places. Its memory use is
  therefore still O(n^2); only the time is reduced.
- The 17850-place run used ds=100, which is a shorter route length than at skip 5. Its lower
  recall (R@P99 0.82) reflects that choice and is not a failure.
- At exit, Octave prints `error: ignoring const execution_exception& while preparing to exit`.
  It is harmless; the exit status is still 0.

## Comparison with Try to Start It! (2018)

In "Try to Start It!" (RA-L 2019, Table II), Fast-SeqSLAM [3] was listed with the problem "No
instructions", marked as fixed ("demonstration scripts were identified"), using MATLAB R2015a on
Ubuntu 14.04.

- **Still occurs:** the README still has no instructions. It does not say how to run the demo,
  which MATLAB version or toolboxes are needed, how to build FLANN, or where to put the datasets.
  Table I's missing OS/dependency information is also still missing. The repo has had no code
  changes since 2017-08; it has only a README typo fix and a placeholder CI workflow.
- **Fixed / still fine:** the demonstration script (`demo/demo.m`) is still there, and the
  Nordland download URL still works (via https).
- **New in this replication (not reported in 2018):**
  - `params.K` and `params.target_precision` are read but defined in no commit, so the demo
    stops with an undefined-field error even under MATLAB.
  - The UofA dataset is only on Google Drive.
  - Without MATLAB, the Computer Vision Toolbox `extractHOGFeatures`, `table`, and the
    MATLAB-only MEX binaries all need replacing. With these shims and a rebuilt MEX, the code runs
    in free software (Octave) inside Docker. In 2018 that was not attempted, because MATLAB code
    was run natively.
