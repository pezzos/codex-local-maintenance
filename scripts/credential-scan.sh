#!/bin/sh
set -eu

patterns='(gho_|ghp_|github_pat_|BEGIN (RSA|OPENSSH|EC|DSA) PRIVATE KEY|xox[baprs]-|-----BEGIN [A-Z ]*PRIVATE KEY-----)'

if grep -RInE "$patterns" . \
  --exclude-dir=.git \
  --exclude='credential-scan.sh'; then
  echo "Potential credential pattern found." >&2
  exit 1
fi

echo "No obvious credential patterns found."
