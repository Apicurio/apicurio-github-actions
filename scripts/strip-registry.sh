#!/usr/bin/env bash
# Prints an image reference's name:tag with any leading registry host stripped -- the
# same rule used by image-hashes.sh (a first path segment containing '.' or ':', or
# literally 'localhost', the way Docker itself tells a registry host from a Docker Hub
# namespace).
#
# Usage: strip-registry.sh <image-ref>
set -euo pipefail

image="$1"
first="${image%%/*}"
rest="${image#*/}"
if [[ "$image" == */* ]] && { [[ "$first" == *"."* ]] || [[ "$first" == *":"* ]] || [[ "$first" == "localhost" ]]; }; then
  echo "$rest"
else
  echo "$image"
fi
