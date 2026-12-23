#!/usr/bin/env bash
# Offline GPU regression: run with the serving process stopped, using a long-generation
# fixture (one JSON array entry with a nonempty `ids` array of rendered prompt IDs).
# Example: check_hip_parity.sh ./strata-nemochonk Ultra.strata DMTP5.strata prompts.json
set -euo pipefail
if [[ $# != 4 ]]; then
    echo "usage: $0 ENGINE MODEL DMTP5 PROMPTS_JSON" >&2
    exit 2
fi
engine=$1
args=(--model "$2" --dmtp5 "$3" --prompts "$4" --first-prompt 0 --ctx 262144)
# ident alone prints the mismatch count but does not signal it via exit status.
# Require the expected 5 rows and real MTP use so a no-op cannot pass.
log=$(mktemp)
trap 'rm -f "$log"' EXIT
"$engine" ident "${args[@]}" --gen 4 | tee "$log"
grep -Eq '^IDENT first layer that differs: -1; final-hidden words that differ 0 of 15360; logits that differ 0 of 1310720$' "$log"
"$engine" ident2 "${args[@]}" --gen 1536 | tee "$log"
grep -Eq '^IDENT2 [1-9][0-9]* windows, [1-9][0-9]{3,} rows checked against the plain run, 0 rows differ' "$log"
"$engine" spec2 "${args[@]}" --gen 1536 --max-prompts 1 | tee "$log"
grep -Eq 'identical YES \(prefix 1536/1536\).*mtp used [1-9][0-9]* [1-9][0-9]*/' "$log"
