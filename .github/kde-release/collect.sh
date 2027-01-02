#!/usr/bin/env bash
# Collects the newest aarch64 build of every package this branch changes
# against Termux, from the runs of the Packages workflow.
# usage: collect.sh OUTDIR (needs gh, and GH_REPO)
set -euo pipefail

out="$1"
mkdir -p "$out"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

git fetch -q --no-tags https://github.com/termux/termux-packages master
base="$(git merge-base FETCH_HEAD HEAD)"

declare -A recipe_of=() left=()
while read -r dir; do
	[ -f "$dir/build.sh" ] || continue
	left[$dir]=1
	recipe_of[${dir#*/}]="$dir"
	for sub in "$dir"/*.subpackage.sh; do
		[ -e "$sub" ] && recipe_of[$(basename "$sub" .subpackage.sh)]="$dir"
	done
done < <(git diff --name-only --no-renames "$base" HEAD -- packages root-packages x11-packages \
	| cut -d/ -f1,2 | sort -u)
echo "${#left[@]} packages to collect"

for sha in $(git rev-list "$base..HEAD"); do
	[ "${#left[@]}" -gt 0 ] || break
	for run in $(gh api "repos/$GH_REPO/actions/workflows/packages.yml/runs?head_sha=$sha" \
		--jq '.workflow_runs[].id'); do
		ok="$(gh api "repos/$GH_REPO/actions/runs/$run/jobs?per_page=100" \
			--jq '.jobs[] | select(.name == "build (aarch64)") | .conclusion')"
		[ "$ok" = success ] || continue
		rm -rf "$tmp/run"
		if ! gh run download "$run" -n "debs-aarch64-$sha" -D "$tmp/run"; then
			echo "run $run of ${sha:0:10}: its packages are gone"
			continue
		fi
		tar xf "$tmp/run/debs-aarch64-$sha.tar" -C "$tmp/run"

		declare -A found=()
		for deb in "$tmp"/run/debs/*.deb; do
			[ -e "$deb" ] || continue
			dir="${recipe_of[$(dpkg-deb -f "$deb" Package)]:-}"
			if [ -z "$dir" ] || [ -z "${left[$dir]:-}" ]; then continue; fi
			# built before the recipe's last change: too old
			git diff --quiet "$sha" HEAD -- "$dir" || continue
			cp "$deb" "$out/"
			found[$dir]=1
		done
		echo "run $run of ${sha:0:10}: ${#found[@]} packages"
		for dir in "${!found[@]}"; do
			unset "left[$dir]"
		done
		unset found
	done
done

if [ "${#left[@]}" -gt 0 ]; then
	echo "No finished build for: ${!left[*]}"
	echo "Build these first (Packages workflow), then push kde-release again."
	exit 1
fi
