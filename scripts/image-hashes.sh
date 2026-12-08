#!/usr/bin/env bash
# Prints one sorted hash per line for a list of image references, one per input line.
#
# Each image's registry host, if it has one (a first path segment containing '.' or ':',
# or literally 'localhost' -- the same rule Docker itself uses to tell a registry host
# from a Docker Hub namespace), is stripped before hashing: which registry a job happens
# to push to or pull from is incidental, not part of an image's identity for this purpose.
# The remaining name:tag is hashed (sha256, truncated) to keep each hash short regardless
# of how long an image's name is.
#
# Known limitation: this only strips one leading registry-host segment. Two registries
# that use different path depths for what a human would call "the same image" (for
# example quay.io/apicurio/apicurio-registry vs. localhost:5000/apicurio-registry) still
# hash differently.
#
# Usage: image-hashes.sh <<< "$images"   (one reference per line)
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

printf '%s\n' "${hashes[@]}" | sort
