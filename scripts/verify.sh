#!/usr/bin/env bash
# Checks a deployed lab: the VM is running with the expected hardening, the bucket is locked
# down, and the VM has written a heartbeat through its least-privilege service account.
# Run from the repository root after terraform apply.
set -euo pipefail

HEARTBEAT_WAIT_SECONDS=300
POLL_SECONDS=15
FAILURES=0

pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; FAILURES=$((FAILURES + 1)); }

# expect DESCRIPTION ACTUAL EXPECTED: pass when ACTUAL equals EXPECTED
expect() {
  if [[ "$2" == "$3" ]]; then
    pass "$1"
  else
    fail "$1 (expected '$3', got '$2')"
  fi
}

PROJECT=$(gcloud config get-value project 2>/dev/null)
VM=$(terraform output -raw vm_name)
ZONE=$(terraform output -raw vm_zone)
BUCKET=$(terraform output -raw bucket_name)
PREFIX=$(terraform output -raw heartbeat_prefix)
SA=$(terraform output -raw vm_service_account)
echo "project $PROJECT, vm $VM ($ZONE), bucket $BUCKET"

STATUS=$(gcloud compute instances describe "$VM" --zone "$ZONE" --format='value(status)')
expect "VM is running" "$STATUS" "RUNNING"

MACHINE=$(gcloud compute instances describe "$VM" --zone "$ZONE" --format='value(machineType.basename())')
expect "VM is e2-micro (free tier)" "$MACHINE" "e2-micro"

EXTERNAL=$(gcloud compute instances describe "$VM" --zone "$ZONE" \
  --format='value(networkInterfaces[0].accessConfigs[0].natIP)')
expect "VM has no external IP" "$EXTERNAL" ""

SECURE_BOOT=$(gcloud compute instances describe "$VM" --zone "$ZONE" \
  --format='value(shieldedInstanceConfig.enableSecureBoot)')
expect "Shielded VM secure boot is on" "$SECURE_BOOT" "True"

VM_SA=$(gcloud compute instances describe "$VM" --zone "$ZONE" --format='value(serviceAccounts[0].email)')
expect "VM runs as its dedicated service account" "$VM_SA" "$SA"

PAP=$(gcloud storage buckets describe "gs://$BUCKET" --format='value(public_access_prevention)')
expect "bucket blocks public access" "$PAP" "enforced"

UBLA=$(gcloud storage buckets describe "gs://$BUCKET" --format='value(uniform_bucket_level_access)')
expect "bucket uses uniform access" "$UBLA" "True"

echo "waiting up to ${HEARTBEAT_WAIT_SECONDS}s for the VM's heartbeat"
WAITED=0
OBJECT=""
while (( WAITED < HEARTBEAT_WAIT_SECONDS )); do
  OBJECT=$(gcloud storage ls "gs://$BUCKET/$PREFIX" 2>/dev/null | tail -n 1 || true)
  [[ -n "$OBJECT" ]] && break
  sleep "$POLL_SECONDS"
  WAITED=$((WAITED + POLL_SECONDS))
done
if [[ -n "$OBJECT" ]]; then
  pass "heartbeat found: $OBJECT"
  gcloud storage cat "$OBJECT"
  echo
else
  fail "no heartbeat under gs://$BUCKET/$PREFIX after ${HEARTBEAT_WAIT_SECONDS}s (check the VM's serial output)"
fi

if (( FAILURES == 0 )); then
  echo "all checks passed"
else
  echo "$FAILURES check(s) failed"
  exit 1
fi
