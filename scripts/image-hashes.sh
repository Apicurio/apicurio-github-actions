#!/usr/bin/env bash
# Prints one sorted hash per line for a list of image references, one per input line.
#
# Each full reference (registry included) is hashed as given (sha256, truncated) to keep
# each hash short regardless of how long an image's name is. A save-docker-image call and
# a load-docker-image call (or a load-docker-image subset lookup) only match if given the
# exact same reference, registry included -- retag an image first if save and load need to
# refer to it under different registries.
#
# Usage: image-hashes.sh <<< "$images"   (one reference per line)
set -euo pipefail

hashes=()
while IFS= read -r image; do
  image="${image#"${image%%[![:space:]]*}"}"
  image="${image%"${image##*[![:space:]]}"}"
  [ -z "$image" ] && continue
  hashes+=("$(printf '%s' "$image" | sha256sum | cut -c1-8)")
done

if [ "${#hashes[@]}" -eq 0 ]; then
  echo "::error::images input had no non-empty lines" >&2
  exit 1
fi

printf '%s\n' "${hashes[@]}" | sort
