#!/usr/bin/env bash
# Prints one sorted hash per line for a list of image references, one per input line.
#
# Each image's registry host is stripped before hashing (see strip-registry.sh): which
# registry a job happens to push to or pull from is incidental, not part of an image's
# identity for this purpose. The remaining name:tag is hashed (sha256, truncated) to keep
# each hash short regardless of how long an image's name is.
#
# Known limitation: this only strips one leading registry-host segment. Two registries
# that use different path depths for what a human would call "the same image" (for
# example quay.io/apicurio/apicurio-registry vs. localhost:5000/apicurio-registry) still
# hash differently.
#
# Usage: image-hashes.sh <<< "$images"   (one reference per line)
set -euo pipefail

self_dir="$(dirname "${BASH_SOURCE[0]}")"

hashes=()
while IFS= read -r image; do
  image="${image#"${image%%[![:space:]]*}"}"
  image="${image%"${image##*[![:space:]]}"}"
  [ -z "$image" ] && continue
  name_tag="$("$self_dir/strip-registry.sh" "$image")"
  hashes+=("$(printf '%s' "$name_tag" | sha256sum | cut -c1-8)")
done

if [ "${#hashes[@]}" -eq 0 ]; then
  echo "::error::images input had no non-empty lines" >&2
  exit 1
fi

printf '%s\n' "${hashes[@]}" | sort
