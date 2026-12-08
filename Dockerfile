#### Headless GNU Octave image for Fast-SeqSLAM (Siam & Zhang, ICRA 2017) + OpenSeqSLAM baseline.
####
#### Fast-SeqSLAM is MATLAB code (no MATLAB here): it runs unmodified in GNU Octave 9.4 +
#### Octave Forge "image". MATLAB-only pieces are replaced by shims in docker/octave_shims/
#### (extractHOGFeatures = Computer Vision Toolbox; table/table2array/height; imresize
#### 'lanczos3'; matlabpool). The FLANN MEX (flann/nearest_neighbors.cpp; the repo ships only
#### MATLAB .mexa64/.mexw32 binaries) is rebuilt for Octave against Ubuntu's libflann 1.9.
#### Baseline: original OpenSeqSLAM (Suenderhauf 2013) from github.com/OpenSLAM-org/openslam_openseqslam.
####
#### Build (from the repository root):
####   docker build --progress=plain -t osrr/siam1251__fast-seqslam:demo .
#### Data: Nordland 64x32 grayscale 1 fps (467 MB tar, spring + winter used). Either let the
#### container download it, or download once and mount it:
####   docker/get_nordland.sh <data>     # -> <data>/64x32-grayscale-1fps/{spring,winter,...}
#### Run the default demo (Fast-SeqSLAM vs OpenSeqSLAM on Nordland spring->winter, every 10th
#### frame = 3570 places, sequence length 50, N=100 neighbours; then a runtime-scaling sweep;
#### prints "[demo] RESULT: PASS|FAIL"):
####   docker run --rm --cpus=3 --name osrr_fastseqslam \
####     -v <data>/64x32-grayscale-1fps:/data/nordland:ro osrr/siam1251__fast-seqslam:demo
#### Options (env, see docker/run_demo.sh): DEMO_SKIP=10 DEMO_DS=50 DEMO_N=100
####   DEMO_SCALING="40 20" (extra image skips for the timing sweep, "" to skip) DEMO_FAST_ONLY="5 2"
####   (extra Fast-SeqSLAM-only runs) ; -v $PWD/out:/out to keep matches/PR .mat files.
FROM gnuoctave/octave:9.4.0

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        libflann-dev liblz4-dev git ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*

RUN octave-cli --eval "pkg install -forge image" && octave-cli --eval "pkg list"

# Baseline: original OpenSeqSLAM (pinned)
RUN git clone https://github.com/OpenSLAM-org/openslam_openseqslam.git /opt/openseqslam \
 && cd /opt/openseqslam && git checkout 1ff633ba948046887ae84880312097e8d24cbd68

COPY . /opt/fast-seqslam
# FLANN MEX for Octave (same source as the repo's MATLAB binaries)
RUN mkdir -p /opt/fast_seqslam_mex && cd /opt/fast_seqslam_mex \
 && mkoctfile --mex -o nearest_neighbors.mex /opt/fast-seqslam/flann/nearest_neighbors.cpp -lflann \
 && cp -r /opt/fast-seqslam/docker/octave_shims /opt/octave_shims \
 && chmod +x /opt/fast-seqslam/docker/*.sh

ENV OMP_NUM_THREADS=3 OPENBLAS_NUM_THREADS=3
WORKDIR /work
CMD ["/opt/fast-seqslam/docker/run_demo.sh"]
