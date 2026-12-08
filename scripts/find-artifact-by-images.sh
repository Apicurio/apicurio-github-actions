#!/usr/bin/env bash
# Finds, among this workflow run's own artifacts, one whose name encodes a superset of
# the image hashes wanted -- so a load-docker-image step asking for only some of what a
# save-docker-image step saved doesn't have to repeat the full list, just what it needs.
#
# Prints the matching artifact name on success. Exits non-zero, with nothing printed, if:
#   - listing this run's artifacts failed (most likely: the token lacks 'actions: read' --
#     add it to the calling workflow's `permissions:` to use this), or
#   - no artifact's hashes are a superset of what's wanted, or
#   - more than one is (ambiguous: several save-docker-image calls in this run produced
#     overlapping image sets) -- give a matching, explicit artifact-name on both the save
#     and the load side instead.
# Either way, the caller falls back to requiring the exact, full list derive-artifact-name.sh
# was given.
#
# Requires: gh, jq. Needs GH_TOKEN (or GITHUB_TOKEN) set, as apicurio-github-actions'
# own actions do by passing `env: GH_TOKEN: ${{ github.token }}`.
#
# Usage: find-artifact-by-images.sh <<< "$images"   (one reference per line, the subset wanted)
set -euo pipefail

self_dir="$(dirname "${BASH_SOURCE[0]}")"

wanted="$("$self_dir/image-hashes.sh")"

# A just-uploaded artifact can take a moment to appear in this listing -- seen directly:
# a save-docker-image upload finalized, and a load-docker-image call half a second later
# found no artifacts at all yet. A few retries absorb that without making every caller
# that isn't racing a fresh upload wait for it.
matches=()
for attempt in 1 2 3; do
  artifacts_json="$(gh api "repos/${GITHUB_REPOSITORY}/actions/runs/${GITHUB_RUN_ID}/artifacts" --paginate)"

  matches=()
  while IFS= read -r name; do
    [ -z "${name}" ] && continue
    case "$name" in
      images-*) ;;
      *) continue ;;
    esac
    candidate_hashes="$(echo "${name#images-}" | tr '-' '\n' | sort)"
    # Every wanted hash must appear in the candidate's hashes for it to be a superset.
    if [ -z "$(comm -23 <(echo "${wanted}") <(echo "${candidate_hashes}"))" ]; then
      matches+=("$name")
    fi
  done < <(echo "${artifacts_json}" | jq -r '.artifacts[].name')

  # Ambiguity is a real result, not a propagation lag -- no point retrying it.
  if [ "${#matches[@]}" -ne 0 ] || [ "$attempt" -eq 3 ]; then
    break
  fi
  echo "::notice::no match on attempt ${attempt}/3 -- a just-uploaded artifact can take a moment to list; retrying" >&2
  sleep 3
done

if [ "${#matches[@]}" -eq 0 ]; then
  echo "::warning::no artifact in this run matched the requested images; falling back to the exact-list derivation" >&2
  exit 1
fi
if [ "${#matches[@]}" -gt 1 ]; then
  echo "::warning::more than one artifact in this run matched the requested images (${matches[*]}); give artifact-name explicitly to disambiguate" >&2
  exit 1
fi

echo "${matches[0]}"
