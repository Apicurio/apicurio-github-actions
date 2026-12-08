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
name="images-${sorted[*]}"
unset IFS

# Each hash is 8 chars plus a '-' separator, so the name grows with the image count;
# with enough images its '.tar' basename exceeds Linux's usual 255-byte filename limit
# and the save would fail only after `docker save` ran. Fail here instead, with a
# message pointing at the fix, rather than well past where images were already saved.
max_name_len=$((255 - 4))  # reserve 4 bytes for the '.tar' suffix
if [ "${#name}" -gt "${max_name_len}" ]; then
  echo "::error::derived artifact name is ${#name} chars (max ${max_name_len}) for ${#sorted[@]} image(s) -- give save-docker-image and load-docker-image an explicit, matching 'artifact-name' instead of relying on derivation for this many images" >&2
  exit 1
fi

echo "${name}"
