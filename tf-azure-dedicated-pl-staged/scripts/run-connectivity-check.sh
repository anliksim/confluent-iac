#!/usr/bin/env bash
# Run the connectivity check once from inside the Hub VNet (stage 4) and clean up.
#
# Applies 04-connectivity-check (a short-lived Azure Container Instances container
# that runs scripts/validate-connectivity.sh), prints the result and destroys the
# stage again, even if the check fails or is cancelled.
#
# Usage: scripts/run-connectivity-check.sh [extra terraform apply args, e.g. -var-file=...]
#   KEEP=true scripts/run-connectivity-check.sh   # keep the container group for debugging
#
# Prerequisites: stage 3 applied, 04-connectivity-check/terraform.tfvars filled in,
# `az login` done (the az CLI reads the container's result).
set -euo pipefail

cd "$(dirname "$0")/../04-connectivity-check"

if [ ! -f terraform.tfvars ]; then
  echo "04-connectivity-check/terraform.tfvars not found. Copy terraform.tfvars.example and adjust it." >&2
  exit 1
fi

cleanup() {
  local rc=$?
  trap - EXIT
  if [ "${KEEP:-false}" = "true" ]; then
    echo "KEEP=true: not destroying. Run 'terraform destroy' in 04-connectivity-check when done."
  else
    echo "Deleting the connectivity check container..."
    if ! terraform destroy -auto-approve -input=false >/dev/null; then
      echo "Destroy failed. Run 'terraform destroy' in 04-connectivity-check manually." >&2
      rc=1
    fi
  fi
  exit "$rc"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

terraform init -input=false >/dev/null
terraform apply -auto-approve -input=false "$@"
