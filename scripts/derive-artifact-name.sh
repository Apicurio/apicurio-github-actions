#!/usr/bin/env bash
# Derives a deterministic artifact name from a list of image references, so that a
# save-docker-image step and a load-docker-image step that are given the same `images`
# input always agree on the artifact name, with nothing to keep in sync by hand.
# Sorting the underlying hashes (see image-hashes.sh) means the same set of images
# produces the same name regardless of the order they were listed in.
#
# This treats `images` as the *entire* set the matching save-docker-image step saved --
# it cannot tell a deliberate subset from a different set. load-docker-image's own
# artifact-lookup step tries the Actions API first for that reason, and only falls back
# to this exact-match derivation if that lookup isn't available or doesn't find one.
#
# Usage: derive-artifact-name.sh <<< "$images"   (one reference per line)
set -euo pipefail

# A plain command-substitution assignment (not `mapfile < <(...)`) so that image-hashes.sh
# failing (e.g. on empty input) actually stops this script under `set -e` -- a process
# substitution's exit status is not propagated to the command reading from it, and a
# previous version of this script silently printed "images-" with no hashes instead of
# failing when its input was empty.
hash_lines="$("$(dirname "${BASH_SOURCE[0]}")/image-hashes.sh")"
mapfile -t sorted <<< "${hash_lines}"
IFS=-
echo "images-${sorted[*]}"
