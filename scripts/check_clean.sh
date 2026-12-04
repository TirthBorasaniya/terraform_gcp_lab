#!/usr/bin/env bash
# After terraform destroy (main stack, then bootstrap), confirms nothing from the lab is left
# that could cost money. Looks for resources carrying the lab label or naming pattern.
set -euo pipefail

LAB_LABEL="labels.lab=ie7374-terraform"
LEFTOVERS=0

check() {
  local description=$1 output=$2
  if [[ -z "$output" ]]; then
    echo "CLEAN     $description"
  else
    echo "LEFTOVER  $description:"
    while IFS= read -r line; do
      echo "          $line"
    done <<< "$output"
    LEFTOVERS=$((LEFTOVERS + 1))
  fi
}

check "VM instances" "$(gcloud compute instances list --filter="$LAB_LABEL" --verbosity=error --format='value(name)')"
check "disks" "$(gcloud compute disks list --filter="$LAB_LABEL" --verbosity=error --format='value(name)')"
check "VPC networks" "$(gcloud compute networks list --filter='name~^tf-lab-' --format='value(name)')"
check "firewall rules" "$(gcloud compute firewall-rules list --filter='name~^tf-lab-' --format='value(name)')"
check "buckets" "$(gcloud storage buckets list --format='value(name)' | grep -E -- '-(tf-lab-|tfstate-)' || true)"
check "service accounts" "$(gcloud iam service-accounts list --filter='email~^tf-lab-' --format='value(email)')"

if (( LEFTOVERS == 0 )); then
  echo "nothing from the lab is left in this project"
else
  echo "$LEFTOVERS kind(s) of resources remain; run terraform destroy again or delete them in the console"
  exit 1
fi
