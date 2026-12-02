#!/usr/bin/env bash
# Called by terraform_data.result (main.tf). Waits until the connectivity check
# container has terminated, prints its logs and exits with its exit code.
set -uo pipefail

az_args=(--subscription "$AZ_SUBSCRIPTION" --resource-group "$RESOURCE_GROUP" --name "$CONTAINER_GROUP")
deadline=$((SECONDS + TIMEOUT_SECONDS))

echo "Waiting for $CONTAINER_GROUP to finish (timeout ${TIMEOUT_SECONDS}s)..."
while :; do
  state=$(az container show "${az_args[@]}" --query "containers[0].instanceView.currentState.state" -o tsv 2>/dev/null)
  [ "$state" = "Terminated" ] && break
  if [ "$SECONDS" -ge "$deadline" ]; then
    echo "Timed out (state: ${state:-unknown}). Container events:" >&2
    az container show "${az_args[@]}" --query "containers[0].instanceView.events[].[lastTimestamp, reason, message]" -o tsv >&2
    az container logs "${az_args[@]}" >&2
    exit 1
  fi
  sleep 10
done

echo "----- connectivity check output -----"
az container logs "${az_args[@]}"
echo "-------------------------------------"

code=$(az container show "${az_args[@]}" --query "containers[0].instanceView.currentState.exitCode" -o tsv)
if [ "${code:-1}" != "0" ]; then
  echo "Connectivity check failed (exit code ${code:-unknown})." >&2
  exit 1
fi
echo "Connectivity check passed."
