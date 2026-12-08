# CLAUDE.md

## What this is
MATLAB implementation of **Fast-SeqSLAM: A fast appearance based place recognition algorithm**
(S. M. Siam, H. Zhang, ICRA 2017, DOI 10.1109/ICRA.2017.7989671). It is a modified OpenSeqSLAM
(Suenderhauf 2013): instead of the full O(n^2) image difference matrix, each query image is
described by a HOG descriptor (`extractHOGFeatures`, 32x32 resized gray image, 8x8 cells) and only
its N approximate nearest neighbours (FLANN kd-tree, Manhattan distance) in the reference sequence
get a real distance; all other entries are set to a large constant. Sequence matching
(`doFindMatchesModified.m`) then only evaluates trajectories ending at the K best candidates of a
column plus the predicted continuation of previous good trajectories.

## Layout
- `fast_seqSlam/openSeqSLAM.m` - pipeline: `doPreprocessing` (gray, resize, HOG) ->
  `doDifferenceMatrix_noMutualConstraint` (FLANN ANN, sparse-ish D) -> optional
  `doContrastEnhancement` (off by default) -> `doFindMatchesModified`.
  `doDifferenceMatrix.m` = variant with mutual (cross-check) constraint; `b_*`, `back_*`,
  `previous stable_*`, `CMakeFiles/` are older copies.
- `flann/` (= `fast_seqSlam/flann/`) - FLANN MATLAB bindings: `.m` wrappers + `nearest_neighbors.cpp`
  MEX source; only MATLAB binaries (`.mexa64`, `.mexw32`) are shipped.
- `demo/demo.m`, `demo/defaultParameters.m` - demo on the UofA day/evening dataset (Google Drive
  link in `dataset/uofa_dataset_drive_link`; images not included). `fast_seqSlam/showPrecisionCurve.m`
  computes the PR curve.
- `dataset/nordland/getDataset.sh` - Nordland 64x32 grayscale 1 fps (still online, 467 MB).
- `graphs/` - scripts + saved PR curves / timing tables used for the paper figures.
- `draw_features/` - HOG/SIFT feature figures (Lowe's siftDemoV4 binary).

## Known problems in the code
- `params.K` (doFindMatchesModified) and `params.target_precision` (difference matrix) are used but
  never set in `defaultParameters.m`; the demo crashes without them.
- `demo.m` points to `../../datasets/UofA_dataset/...` (outside the repo) and saves to
  `results/`, `prcurve/` which must exist. `showPrecisionCurve` has debug lines (`idx(166)`) that fail
  for fewer than 166 images.
- MATLAB toolboxes: Computer Vision (`extractHOGFeatures`), Image Processing (`imresize`,
  `rgb2gray`), `table`/`intersect` on tables.

## Docker (OSRR replication)
GNU Octave 9.4 (`gnuoctave/octave:9.4.0`) + Forge `image`; no MATLAB.
- `Dockerfile` - installs libflann-dev, builds `flann/nearest_neighbors.cpp` as an Octave MEX,
  clones original OpenSeqSLAM (baseline, pinned 1ff633b), copies shims.
- `docker/octave_shims/` - `extractHOGFeatures` (re-implementation, MATLAB defaults),
  `table`/`table2array`/`height` (plain matrices), `imresize` (lanczos3), `matlabpool`.
- `docker/octave/run_method.m` - headless driver: `run_method('fast'|'seqslam', datadir, skip, nmax, ds, N, outdir)`
  on Nordland spring (reference) vs winter (query); sets the missing `K`, `target_precision`.
- `docker/octave/pr_metrics.m` - precision/recall vs frame-aligned ground truth (tolerance <4 frames).
- `docker/run_demo.sh` - default CMD: main comparison (every 10th frame, ds=50, N=100), timing
  sweep, Fast-SeqSLAM-only runs at larger n; prints `[demo] RESULT: PASS|FAIL`.
- `docker/get_nordland.sh <dir>` - dataset download.

```
docker build --progress=plain -t osrr/siam1251__fast-seqslam:demo .
docker/get_nordland.sh <data>
docker run --rm --cpus=3 --name osrr_fastseqslam -v <data>/64x32-grayscale-1fps:/data/nordland:ro \
    -v $PWD/out:/out osrr/siam1251__fast-seqslam:demo
```

<!-- osrr-prebuilt-image -->
- Prebuilt image (instead of building): the fork's GitHub Actions workflow (`.github/workflows/osrr-docker.yml`)
  builds this Dockerfile on every push to `osrr-replication` and publishes it as a public package (linux/amd64):
  `docker pull ghcr.io/opensourceroboticsrepos/siam1251__fast-seqslam:demo`
  `docker tag ghcr.io/opensourceroboticsrepos/siam1251__fast-seqslam:demo osrr/siam1251__fast-seqslam:demo`
  then use the same `docker run` command as above. The demo itself still runs locally (data/GPU as noted above).
