#!/bin/bash
# Download + extract the Nordland 64x32 grayscale 1 fps dataset (467 MB) used by OpenSeqSLAM
# and Fast-SeqSLAM (same URL as dataset/nordland/getDataset.sh, now https).
set -e
dest=${1:-.}
mkdir -p "$dest" && cd "$dest"
[ -f 64x32-grayscale-1fps.tar ] || curl -fL -o 64x32-grayscale-1fps.tar \
    https://www.tu-chemnitz.de/etit/proaut/datasets/nordland/64x32-grayscale-1fps.tar
tar xf 64x32-grayscale-1fps.tar
ls -d "$PWD"/64x32-grayscale-1fps/*
