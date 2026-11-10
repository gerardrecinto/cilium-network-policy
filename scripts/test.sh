#!/usr/bin/env bash
# Checks the policies actually change traffic. Exits non-zero on the first surprise.
set -uo pipefail
cd "$(dirname "$0")/.."
NS=shop
fail=0

curl_from() { # deploy, extra curl args...
  local from=$1; shift
  kubectl -n $NS exec deploy/"$from" -- curl -s -o /dev/null -w '%{http_code}' --max-time 4 "$@" 2>/dev/null || true
}
expect() { # description, got, want
  if [ "$2" = "$3" ]; then echo "ok    $1 -> $2"; else echo "FAIL  $1 -> got '$2' want '$3'"; fail=1; fi
}

echo "-- before any policy: everything is open"
expect "intruder GET backend" "$(curl_from intruder http://backend)" 200
expect "frontend GET backend" "$(curl_from frontend http://backend)" 200

echo "-- default deny ingress"
kubectl apply -f manifests/policy-default-deny.yaml >/dev/null
sleep 5
expect "intruder GET backend" "$(curl_from intruder http://backend)" 000
expect "frontend GET backend" "$(curl_from frontend http://backend)" 000

echo "-- allow frontend GET / only (L7)"
kubectl apply -f manifests/policy-frontend-to-backend.yaml >/dev/null
sleep 5
expect "frontend GET /"        "$(curl_from frontend http://backend/)" 200
expect "frontend POST /"       "$(curl_from frontend -X POST http://backend/)" 403
expect "frontend GET /other"   "$(curl_from frontend http://backend/other)" 403
expect "intruder GET /"        "$(curl_from intruder http://backend/)" 000

exit $fail
