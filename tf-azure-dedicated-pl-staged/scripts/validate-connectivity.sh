#!/usr/bin/env bash
# Validate Private Link connectivity to the Dedicated cluster.
#
# Run this on a VM in the Hub VNet (or in a spoke that resolves DNS through the
# hub, or is linked to the Private DNS zone). Terraform itself runs outside the
# private network and cannot do these checks.
#
# Usage:
#   scripts/validate-connectivity.sh <bootstrap-endpoint> [<kafka-api-key> <kafka-api-secret>]
#
# Get the inputs where Terraform ran:
#   cd 03-dedicated-cluster
#   terraform output -raw kafka_bootstrap_endpoint     # e.g. SASL_SSL://lkc-abc12.dom123.westeurope.azure.confluent.cloud:9092
#   terraform output -raw kafka_api_key
#   terraform output -raw kafka_api_secret
#
# Checks:
#   1. DNS: bootstrap host and zonal broker names resolve to private IPs.
#   2. TCP + TLS: bootstrap host is reachable on 9092 and 443.
#   3. Kafka (optional, needs kcat + API key): metadata request lists brokers,
#      and every broker resolves and is reachable on 9092.
set -uo pipefail

if [ $# -lt 1 ]; then
  sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'
  exit 1
fi

BOOTSTRAP="${1#*://}"          # strip SASL_SSL:// prefix
HOST="${BOOTSTRAP%%:*}"
PORT="${BOOTSTRAP##*:}"; [ "$PORT" = "$HOST" ] && PORT=9092
DOMAIN="${HOST#*.}"            # network DNS domain = Private DNS zone name
API_KEY="${2:-}"
API_SECRET="${3:-}"

FAILED=0
pass() { printf '  \033[32mPASS\033[0m %s\n' "$*"; }
fail() { printf '  \033[31mFAIL\033[0m %s\n' "$*"; FAILED=1; }
info() { printf '  INFO %s\n' "$*"; }

resolve() {
  # Prints the A records of $1, one per line.
  if command -v dig >/dev/null; then
    dig +short A "$1" | grep -E '^[0-9.]+$'
  else
    getent ahostsv4 "$1" | awk '{print $1}' | sort -u
  fi
}

is_private() {
  [[ $1 =~ ^10\. ]] || [[ $1 =~ ^192\.168\. ]] || [[ $1 =~ ^172\.(1[6-9]|2[0-9]|3[01])\. ]]
}

check_private_dns() {
  local name=$1 ips
  ips=$(resolve "$name" | tr '\n' ' ')
  if [ -z "$ips" ]; then
    fail "$name does not resolve (check Private DNS zone, VNet link, DNS forwarding)"
    return
  fi
  for ip in $ips; do
    if ! is_private "$ip"; then
      fail "$name resolves to public IP $ip (expected private endpoint IPs)"
      return
    fi
  done
  pass "$name -> $ips"
}

check_tls() {
  local host=$1 port=$2
  if ! timeout 5 bash -c "exec 3<>/dev/tcp/$host/$port" 2>/dev/null; then
    fail "TCP $host:$port not reachable (check NSG/UDR/firewall and private endpoint state)"
    return
  fi
  if echo | timeout 10 openssl s_client -connect "$host:$port" -servername "$host" -verify_return_error >/dev/null 2>&1; then
    pass "TLS handshake $host:$port"
  else
    fail "TCP $host:$port open, but TLS handshake failed (TLS inspection on a firewall?)"
  fi
}

echo "Bootstrap: $HOST:$PORT"
echo "DNS zone:  $DOMAIN"

echo
echo "1. DNS resolution"
check_private_dns "$HOST"
for zone in 1 2 3; do
  check_private_dns "validate.az${zone}.${DOMAIN}"
done

echo
echo "2. TCP + TLS to bootstrap"
check_tls "$HOST" "$PORT"
check_tls "$HOST" 443

echo
echo "3. Kafka metadata and broker reachability"
if [ -z "$API_KEY" ] || [ -z "$API_SECRET" ]; then
  info "skipped (no API key/secret given)"
elif ! command -v kcat >/dev/null; then
  info "skipped (kcat not installed, e.g. 'sudo apt-get install kcat')"
else
  METADATA=$(timeout 30 kcat -L -b "$HOST:$PORT" \
    -X security.protocol=SASL_SSL -X sasl.mechanisms=PLAIN \
    -X sasl.username="$API_KEY" -X sasl.password="$API_SECRET" 2>&1)
  if [ $? -ne 0 ]; then
    fail "metadata request failed: $(echo "$METADATA" | tail -1)"
  else
    BROKERS=$(echo "$METADATA" | grep -oE 'at [^ ]+:[0-9]+' | awk '{print $2}' | sort -u)
    pass "metadata OK, $(echo "$BROKERS" | wc -l) broker(s)"
    for b in $BROKERS; do
      check_private_dns "${b%%:*}"
      check_tls "${b%%:*}" "${b##*:}"
    done
  fi
fi

echo
if [ $FAILED -eq 0 ]; then
  echo "All checks passed."
else
  echo "Some checks failed. See 'Troubleshooting' in README.md."
fi
exit $FAILED
