#!/bin/bash

set -euo pipefail

diff_output=$(git diff origin/main -- readme.md)

# Find the added list links in the diff (lines starting with +) and strip the anchor.
# grep exits non-zero when a PR adds no such link, which is not an error here.
repos_to_lint=$(
	printf '%s\n' "$diff_output" |
	grep '^+' |
	grep -Eo 'https.*#readme' |
	sed 's/#readme//' |
	sort -u || true
)

if [ -z "$repos_to_lint" ]; then
	echo "No new link found in the format:  https://....#readme"
	exit 0
fi

exit_code=0

while IFS= read -r repo; do
	echo "Cloning $repo"

	clone_dir=$(mktemp -d)

	if ! git clone "$repo" "$clone_dir"; then
		echo "::error::Failed to clone $repo"
		exit_code=1
		rm -rf "$clone_dir"
		continue
	fi

	if ! (cd "$clone_dir" && npx --yes awesome-lint); then
		echo "::error::awesome-lint failed for $repo"
		exit_code=1
	fi

	rm -rf "$clone_dir"
done <<< "$repos_to_lint"

exit "$exit_code"
