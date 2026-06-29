#!/usr/bin/env bash
# Paymob Integration Test Script
# Run this to verify a Paymob integration works end-to-end
# Usage: PAYMOB_SECRET_KEY=sk_test_xxx PAYMOB_BASE_URL=https://accept.paymob.com ./test-paymob-flow.sh

set -euo pipefail

: "${PAYMOB_SECRET_KEY:?Required: set PAYMOB_SECRET_KEY}"
: "${PAYMOB_INTEGRATION_ID:?Required: set PAYMOB_INTEGRATION_ID}"
: "${PAYMOB_BASE_URL:=https://accept.paymob.com}"

PASS=0
FAIL=0

check() {
  local name="$1" exit="$2"
  if [ "$exit" -eq 0 ]; then
    echo "  ✅ $name"
    PASS=$((PASS + 1))
  else
    echo "  ❌ $name"
    FAIL=$((FAIL + 1))
  fi
}

echo "═══ Paymob Integration Test Suite ═══"
echo "Base URL: $PAYMOB_BASE_URL"
echo

# --- Test 1: Create Intention ---
echo "--- 1. Create Intention ---"
RESPONSE=$(curl -s -X POST "${PAYMOB_BASE_URL}/v1/intention/" \
  -H "Authorization: Token ${PAYMOB_SECRET_KEY}" \
  -H "Content-Type: application/json" \
  -d '{
    "amount": 10000,
    "currency": "EGP",
    "payment_methods": ['"${PAYMOB_INTEGRATION_ID}"'],
    "billing_data": {
      "first_name": "Test","last_name": "User","email": "test@example.com",
      "phone_number": "+201001234567","apartment": "NA","floor": "NA",
      "street": "NA","building": "NA","shipping_method": "NA",
      "postal_code": "NA","city": "NA","country": "EG","state": "NA"
    },
    "customer": {"first_name": "Test","last_name": "User","email": "test@example.com"},
    "items": [{"name": "Test Item","amount": 10000,"description": "Test","quantity": 1}]
  }')

CLIENT_SECRET=$(echo "$RESPONSE" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('client_secret',''))" 2>/dev/null || echo "")
INTENTION_ID=$(echo "$RESPONSE" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('id',''))" 2>/dev/null || echo "")

check "Create Intention (got client_secret)" $( [ -n "$CLIENT_SECRET" ] && echo 0 || echo 1 )

# --- Test 2: Retrieve Intention Element Data ---
echo "--- 2. Retrieve Intention Details ---"
# This endpoint is public (no auth) but requires public key which we don't have in test
# So we skip this test in automated mode

# --- Test 3: Update Intention ---
echo "--- 3. Update Intention ---"
if [ -n "$CLIENT_SECRET" ]; then
  UPDATE_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" -X PUT "${PAYMOB_BASE_URL}/v1/intention/${CLIENT_SECRET}" \
    -H "Authorization: Token ${PAYMOB_SECRET_KEY}" \
    -H "Content-Type: application/json" \
    -d '{"amount": 15000}')
  check "Update Intention (HTTP $UPDATE_RESPONSE)" $( [ "$UPDATE_RESPONSE" = "200" ] || [ "$UPDATE_RESPONSE" = "204" ] && echo 0 || echo 1 )
else
  echo "  ⏭️  Skipped (no client_secret from previous test)"
fi

echo
echo "═══ Results: $PASS passed, $FAIL failed ═══"
exit $FAIL
