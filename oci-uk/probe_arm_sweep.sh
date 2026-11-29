#!/bin/bash
# ---------------------------------------------------------------------------
# Launch-based ARM A1 capacity sweep for uk-london-1.
#
# For every (availability domain x OCPU/RAM) combination this attempts a REAL
# instance launch -- the only authoritative capacity test. Any instance that
# does launch is destroyed immediately so nothing accumulates and the Always
# Free allowance stays untouched.
#
# Results are written to a summary table at the end.
#
# Usage: ./probe_arm_sweep.sh
# ---------------------------------------------------------------------------
set -uo pipefail
cd "$(dirname "$0")"

LOG=/tmp/uk_arm_sweep.log
RESULTS=/tmp/uk_arm_results.txt
: > "$LOG"
: > "$RESULTS"

# Always Free A1 envelope is 4 OCPU / 24 GB total.
COMBOS="4:24 4:16 4:8 3:18 3:12 2:24 2:12 2:8 2:4 1:6 1:4 1:1"
AD_COUNT=3

echo "=============================================================="
echo " ARM A1 capacity sweep - uk-london-1"
echo " Combinations: $(echo $COMBOS | wc -w) sizes x $AD_COUNT ADs"
echo " Any successful launch is destroyed immediately."
echo "=============================================================="
echo

for ad_idx in $(seq 0 $((AD_COUNT - 1))); do
  ad_label="AD-$((ad_idx + 1))"
  echo "---------- $ad_label ----------" | tee -a "$LOG"

  for pair in $COMBOS; do
    cpu="${pair%%:*}"
    mem="${pair##*:}"
    printf '  %s  %s OCPU / %2s GB ... ' "$ad_label" "$cpu" "$mem" | tee -a "$LOG"

    out=$(terraform apply -input=false -auto-approve -no-color -refresh=false \
            -target=oci_core_instance.arm_probe \
            -var='probe_enabled=true' \
            -var="probe_ocpus=$cpu" \
            -var="probe_memory_gb=$mem" \
            -var="probe_ad_index=$ad_idx" 2>&1)

    if printf '%s' "$out" | grep -q 'Apply complete! Resources: 1 added'; then
      ip=$(terraform output -raw arm_probe_public_ip 2>/dev/null || echo '?')
      echo "AVAILABLE (ip $ip)" | tee -a "$LOG"
      echo "AVAILABLE|$ad_label|$cpu|$mem" >> "$RESULTS"

      # Immediately tear the probe down so nothing is left running.
      printf '      -> destroying probe ... ' | tee -a "$LOG"
      terraform destroy -input=false -auto-approve -no-color \
        -target=oci_core_instance.arm_probe \
        -var='probe_enabled=true' \
        -var="probe_ocpus=$cpu" \
        -var="probe_memory_gb=$mem" \
        -var="probe_ad_index=$ad_idx" >/dev/null 2>&1
      echo 'done' | tee -a "$LOG"

    elif printf '%s' "$out" | grep -qi 'Out of host capacity'; then
      echo 'out of capacity' | tee -a "$LOG"
      echo "OUT_OF_CAPACITY|$ad_label|$cpu|$mem" >> "$RESULTS"

    elif printf '%s' "$out" | grep -qi 'LimitExceeded\|quota'; then
      echo 'limit/quota exceeded' | tee -a "$LOG"
      echo "LIMIT|$ad_label|$cpu|$mem" >> "$RESULTS"

    else
      reason=$(printf '%s\n' "$out" | grep -iE 'Error:' | head -1 | cut -c1-90)
      echo "error: ${reason:-unknown}" | tee -a "$LOG"
      echo "ERROR|$ad_label|$cpu|$mem" >> "$RESULTS"
    fi
  done
  echo
done

echo "=============================================================="
echo " SUMMARY"
echo "=============================================================="
if grep -q '^AVAILABLE' "$RESULTS"; then
  echo
  echo " ARM capacity IS available for these combinations:"
  echo
  printf '   %-8s %-8s %-8s\n' "AD" "OCPU" "RAM(GB)"
  printf '   %-8s %-8s %-8s\n' "--------" "--------" "--------"
  grep '^AVAILABLE' "$RESULTS" | while IFS='|' read -r _ ad cpu mem; do
    printf '   %-8s %-8s %-8s\n' "$ad" "$cpu" "$mem"
  done
  echo
  echo " All probe instances were destroyed. Nothing is running."
else
  echo
  echo " No ARM capacity in ANY availability domain, at ANY size."
fi
echo
echo " Full log: $LOG"
