#!/usr/bin/env bash
# Derives a deterministic artifact name from a list of image references, so that a
# save-docker-image step and a load-docker-image step that are given the same `images`
# input always agree on the artifact name, with nothing to keep in sync by hand.
#
# Each image's registry host, if it has one (a first path segment containing '.' or ':',
# or literally 'localhost' -- the same rule Docker itself uses to tell a registry host
# from a Docker Hub namespace), is stripped before hashing: which registry a job happens
# to push to or pull from is incidental, not part of an image's identity for this purpose.
# The remaining name:tag is hashed (sha256, truncated) to keep the result short regardless
# of how many images there are or how long their names are, and the hashes are sorted so
# the same set of images produces the same name regardless of the order they were listed
# in.
#
# Known limitation: this only strips one leading registry-host segment. Two registries
# that use different path depths for what a human would call "the same image" (for
# example quay.io/apicurio/apicurio-registry vs. localhost:5000/apicurio-registry) will
# still hash differently. Give both calls an explicit artifact-name in that case.
#
# Usage: derive-artifact-name.sh <<< "$images"   (one reference per line)
set -euo pipefail

hashes=()
while IFS= read -r image; do
  image="${image#"${image%%[![:space:]]*}"}"
  image="${image%"${image##*[![:space:]]}"}"
  [ -z "$image" ] && continue
  first="${image%%/*}"
  rest="${image#*/}"
  name_tag="$image"
  if [[ "$image" == */* ]] && { [[ "$first" == *"."* ]] || [[ "$first" == *":"* ]] || [[ "$first" == "localhost" ]]; }; then
    name_tag="$rest"
  fi
  hashes+=("$(printf '%s' "$name_tag" | sha256sum | cut -c1-8)")
done

if [ "${#hashes[@]}" -eq 0 ]; then
  echo "::error::images input had no non-empty lines" >&2
  exit 1
fi

mapfile -t sorted < <(printf '%s\n' "${hashes[@]}" | sort)
IFS=-
echo "images-${sorted[*]}"
