#!/bin/sh
# Runs on the host (initializeCommand). Links this project's host transcript
# folder to a stable name the devcontainer mount can use, so `claude --resume`
# on the host and in the container share sessions.
#
# Claude Code names a project's transcript folder after its path with every
# non-alphanumeric character replaced by "-", e.g. /home/me/otterly_site ->
# -home-me-otterly-site. devcontainer variables can't do that substitution,
# hence this script.
set -eu

workspace="$1"
projects="$HOME/.claude/projects"
encoded=$(printf '%s' "$workspace" | sed 's/[^a-zA-Z0-9]/-/g')

mkdir -p "$projects/$encoded"
ln -sfn "$projects/$encoded" "$projects/$(basename "$workspace")"
