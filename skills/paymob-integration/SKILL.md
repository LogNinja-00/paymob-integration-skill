---
name: paymob-integration
description: Paymob payment gateway with Intention API, HMAC, and testing.
version: 0.1.0
author: Kiro
repository: https://github.com/LogNinja-00/paymob-integration-skill
license: MIT
tags: [Paymob, Payment, Gateway, Ecommerce, Egypt, KSA, UAE, Oman]
---

# Paymob Payment Gateway Integration

Integrate Paymob into production e-commerce systems using the Intention API (the only official flow — legacy 3-step auth/order/payment-key is deprecated). Covers **Unified Checkout (redirect)**, **Pixel SDK (embedded JS)**, all payment methods across **Egypt, KSA, UAE, Oman**, post-payment operations (refund/void/capture), subscriptions, saved cards (CIT/MIT), Auth/Capture, Quick Links, transaction inquiry, and HMAC webhook validation. Does NOT cover native mobile SDKs (iOS/Android/Flutter/React Native) — those use the same Intention API but have platform-specific rendering.

## When To Use

- Integrating Paymob payment acceptance (cards, mobile wallets, BNPL, Apple Pay, Google Pay, Kiosk)
- Setting up HMAC webhook validation for transaction/card-token/subscription callbacks
- Building subscriptions, saved cards, or auth/capture flows
- Debugging failed payments, 401/406/422 errors, or HMAC mismatches
- Moving from test to live credentials

## Prerequisites

1. A Paymob merchant account (dashboard at https://dashboard.paymob.com)
2. From the Developers → API Keys section: `Secret Key`, `Public Key`, `HMAC Secret`
3. From Developers → Payment Integrations: one or more `Integration ID`s (one per payment method)
4. A webhook/notification endpoint that is publicly accessible (ngrok for local dev)

## Anatomy Of The Intention Flow

```
Backend: POST {base_url}/v1/intention/  →  returns { id, client_secret }
Frontend: Redirect browser to Unified Checkout URL
          OR render Pixel SDK with publicKey + clientSecret
Paymob:  POST callback to notification_url with transaction data + HMAC
Browser: GET redirect to redirection_url with query-param HMAC
```

## Base URLs By Region

| Region | Base URL |
|--------|----------|
| Egypt  | `https://accept.paymob.com` |
| KSA    | `https://ksa.paymob.com` |
| UAE    | `https://uae.paymob.com` |
| Oman   | `https://oman.paymob.com` |

Test credentials (test secret key + test integration IDs) work against the **production** base URL — there is no separate sandbox URL.

## Credentials In The Dashboard

| Credential | Dashboard Path | Usage |
|------------|---------------|-------|
| Secret Key | Developers → API Keys | `Authorization: Token ***` header (server-side only) |
| Public Key | Developers → API Keys | Rendered in frontend (Unified Checkout URL / Pixel SDK) |
| HMAC Secret | Developers → HMAC | SHA-512 for webhook signature validation |
| API Key | Developers → API Keys | Base64-encoded key for Bearer token generation (subscriptions, Quick Links, transaction inquiry) |
| Integration ID | Developers → Payment Integrations | Numeric ID per payment method; pass in `payment_methods` array |

## Procedure

### 1. Create An Intention

```bash
curl -s -X POST "${BASE_URL}/v1/intention/" \
  -H "Authorization: Token ***" \
  -H "Content-Type: application/json" \
  -d '{
    "amount": 10000,
    "currency": "EGP",
    "payment_methods": [123456],
    "billing_data": {
      "first_name": "John","last_name": "Doe","email": "john@example.com",
      "phone_number": "+201****4567","apartment": "NA","floor": "NA",
      "street": "NA","building": "NA","shipping_method": "NA",
      "postal_code": "NA","city": "NA","country": "EG","state": "NA"
    },
    "customer": {"first_name": "John","last_name": "Doe","email": "john@example.com"},
    "items": [{"name": "Product","amount": 10000,"description": "Desc","quantity": 1}],
    "notification_url": "https://mysite.com/webhook/paymob",
    "redirection_url": "https://mysite.com/order/complete"
  }'
```

Key rules:
- **`amount` is always in smallest currency unit** (EGP 50.00 = 5000). The sum of `items[].amount` MUST equal the top-level `amount`.
- **All `billing_data` fields are required.** Use `"NA"` for unused fields. `first_name`, `last_name`, `email`, `phone_number` are mandatory.
- **`payment_methods` is an array of integer Integration IDs.** Test/live status of the secret key MUST match the integration IDs.
- **`notification_url`** receives server-to-server POST callbacks. **`redirection_url`** is for browser GET redirect after payment.
- **`special_reference`** can hold your internal order ID — it returns as `merchant_order_id` in the callback.

Response shape:
```json
{"id": "int_xxx", "client_secret": "cs_xxxxx", "amount": 10000, "currency": "EGP"}
```

### 2. Update An Intention

```http
PUT {base_url}/v1/intention/{client_secret}
Authorization: Token ***
{"amount": 15000, "payment_methods": [123456], "items": [...]}
```

### 3. Render Checkout

#### Unified Checkout (redirect — recommended)
Build this URL server-side and redirect the customer's browser:
```
{base_url}/unifiedcheckout/?publicKey={public_key}&clientSecret={client_secret}
```

#### Pixel SDK (embedded — stays on your site)

```html
<script src="{base_url}/unifiedcheckout/static/scripts/paymob-sdk.js"></script>
<div id="paymob-container"></div>
<script>
const paymob = Paymob.init({
  publicKey: "pk_live_xxx",
  clientSecret: "cs_xxx",
  paymentMethods: ["card", "wallet"],
  elementId: "paymob-container",
  disablePay: false,
  showSaveCard: false,
  forceSaveCard: false,
  beforePaymentComplete: async () => true,
  afterPaymentComplete: (result) => console.log("Done:", result),
  onPaymentCancel: () => console.log("Cancelled"),
  cardValidationChanged: (isValid) => { /* enable/disable btn */ },
  customStyle: { background: "#fff", primaryColor: "#0070f3", borderRadius: "8px" }
});
</script>
```

Pixel methods: `payFromOutside()`, `updateIntentionData({amount: 15000})`
Pixel callbacks: `beforePaymentComplete()`, `afterPaymentComplete(result)`, `onPaymentCancel()`, `cardValidationChanged(isValid)`

### 4. Validate HMAC Webhooks

All HMAC uses **SHA-512 only**. Never SHA-256.

#### Type 1 — Transaction POST Callback (20 fields from `obj.*`)

Concatenate as strings in EXACT order:
```
amount_cents, created_at, currency, error_occured, has_parent_transaction,
obj.id, integration_id, is_3d_secure, is_auth, is_capture, is_refunded,
is_standalone_payment, is_voided, obj.order.id, owner, pending,
source_data.pan, source_data.sub_type, source_data.type, success
```

Node.js example:
```javascript
const crypto = require('crypto');
const fields = [obj.amount_cents, obj.created_at, obj.currency, obj.error_occured,
  obj.has_parent_transaction, obj.id, obj.integration_id, obj.is_3d_secure,
  obj.is_auth, obj.is_capture, obj.is_refunded, obj.is_standalone_payment,
  obj.is_voided, obj.order.id, obj.owner, obj.pending,
  obj.source_data.pan, obj.source_data.sub_type, obj.source_data.type, obj.success];
const computed = crypto.createHmac('sha512', HMAC_SECRET)
  .update(fields.map(String).join('')).digest('hex');
const valid = crypto.timingSafeEqual(Buffer.from(computed), Buffer.from(received));
```

Python example:
```python
import hmac, hashlib
fields = [obj['amount_cents'], obj['created_at'], obj['currency'], obj['error_occured'],
          obj['has_parent_transaction'], obj['id'], obj['integration_id'], obj['is_3d_secure'],
          obj['is_auth'], obj['is_capture'], obj['is_refunded'], obj['is_standalone_payment'],
          obj['is_voided'], obj['order']['id'], obj['owner'], obj['pending'],
          obj['source_data']['pan'], obj['source_data']['sub_type'], obj['source_data']['type'], obj['success']]
s = ''.join(str(f) for f in fields)
computed = hmac.new(secret.encode(), s.encode(), hashlib.sha512).hexdigest()
valid = hmac.compare_digest(computed, received)
```

#### Type 1 — GET Redirect (browser query params)

Same 20 fields but query-param keys differ: `id` (not obj.id), `order_id` (not obj.order.id).

#### Type 2 — Card Token HMAC (8 fields)

```
card_subtype, created_at, email, id, masked_pan, merchant_id, order_id, token
```

#### Type 3 — Subscription HMAC

String = `"{trigger_type}for{subscription_data.id}"` (e.g. `"Subscription Createdfor12345"`)
HMAC is sent in the **request body**, not query params.

### 5. Post-Payment Operations

All use `Authorization: Token ***` header.

```bash
# Refund (full or partial)
curl -X POST "${BASE_URL}/api/acceptance/void_refund/refund" \
  -H "Authorization: Token ***" -H "Content-Type: application/json" \
  -d '{"transaction_id": 12345, "amount_cents": 10000}'

# Void (same-day cancellation only — avoid fees)
curl -X POST "${BASE_URL}/api/acceptance/void_refund/void" \
  -H "Authorization: Token ***" -H "Content-Type: application/json" \
  -d '{"transaction_id": 12345}'

# Capture (finalize an auth-only transaction; auto-voided after 14 days if uncaptured)
curl -X POST "${BASE_URL}/api/acceptance/capture" \
  -H "Authorization: Token ***" -H "Content-Type: application/json" \
  -d '{"transaction_id": 12345, "amount_cents": 10000}'

# Transaction inquiry
curl -X GET "${BASE_URL}/api/acceptance/transactions/12345" \
  -H "Authorization: Token ***"
```

### 6. Transaction Inquiry (by order ID)

First get a Bearer token (60-min expiry):
```bash
curl -X POST "${BASE_URL}/api/auth/tokens" \
  -H "Content-Type: application/json" \
  -d '{"api_key": "'"${API_KEY}"'"}'
# Response: {"token": "bearer_xxxx..."}
```

Then query:
```bash
curl -X POST "${BASE_URL}/api/ecommerce/orders/transaction_inquiry" \
  -H "Authorization: Bearer ***" \
  -H "Content-Type: application/json" \
  -d '{"order_id": 98765}'
# OR by merchant_order_id:
# -d '{"merchant_order_id": "your-special-reference"}'
```

### 7. Quick Links (payment links)

```bash
# Generate Bearer token (same as above)
# Create payment link
curl -X POST "${BASE_URL}/api/ecommerce/payment-links" \
  -H "Authorization: Bearer ***" \
  -H "Content-Type: application/json"

# Cancel payment link
curl -X POST "${BASE_URL}/api/ecommerce/payment-links/cancel" \
  -H "Authorization: Bearer ***" \
  -H "Content-Type: application/json"
```

### 8. Subscriptions

#### Create Subscription Plan
```http
POST {base_url}/api/acceptance/subscription-plans
Authorization: Bearer ***
Content-Type: application/json

{"frequency": 30, "name": "Monthly Plan", "reminder_days": 3, "retrial_days": 2,
 "plan_type": "rent", "number_of_deductions": null, "amount_cents": 10000}
```
Valid frequencies: 7, 15, 30, 60, 90, 180, 360.

#### Attach Plan To Intention
```http
POST {base_url}/v1/intention/
Authorization: Token ***
Content-Type: application/json

{"amount": 10000, "currency": "EGP", "payment_methods": [123456],
 "subscription_plan_id": 789, "subscription_start_date": "2026-01-15", ...}
```

#### Manage Subscription
```
GET    {base_url}/api/acceptance/subscriptions/{id}
PUT    {base_url}/api/acceptance/subscriptions/{id}
POST   {base_url}/api/acceptance/subscriptions/{id}/suspend
POST   {base_url}/api/acceptance/subscriptions/{id}/resume
POST   {base_url}/api/acceptance/subscriptions/{id}/cancel
GET    {base_url}/api/acceptance/subscriptions/{id}/last-transaction
GET    {base_url}/api/acceptance/subscriptions/{id}/transactions
GET    {base_url}/api/acceptance/subscriptions/{id}/card-tokens
POST   {base_url}/api/acceptance/subscriptions/{id}/delete-card   # {"card": card_id}
POST   {base_url}/api/acceptance/subscriptions/{id}/change-primary-card  # {"card": card_id}
```

### 9. Saved Cards

#### CIT (Customer Initiated — customer present, needs CVV)
1. Create intention with `card_tokens: ["token_id"]` (up to 3 tokens)
2. Customer selects saved card in checkout
3. 3DS challenge may apply

#### MIT (Merchant Initiated — no customer interaction)
1. Create a **Moto** intention (use Moto integration ID, not 3DS)
2. Use returned `client_secret` as `payment_token`
3. POST to Pay Request API:
```http
POST {base_url}/api/acceptance/payments/pay
Content-Type: application/json

{"source": {"identifier": "{{card_token}}", "subtype": "TOKEN"},
 "payment_token": "{{client_secret}}"}
```

## Quick Reference (All API Endpoints)

### Intention API
| Method | Endpoint | Auth |
|--------|----------|------|
| POST | `/v1/intention/` | Token |
| PUT | `/v1/intention/{client_secret}` | Token |
| GET | `/v1/intention/element/{public_key}/{client_secret}/` | None |

### Post-Payment
| Method | Endpoint | Auth |
|--------|----------|------|
| POST | `/api/acceptance/void_refund/refund` | Token |
| POST | `/api/acceptance/void_refund/void` | Token |
| POST | `/api/acceptance/capture` | Token |
| GET | `/api/acceptance/transactions/{id}` | Token |

### Management APIs (Bearer Token)
| Method | Endpoint | Auth |
|--------|----------|------|
| POST | `/api/auth/tokens` | API Key |
| POST | `/api/ecommerce/orders/transaction_inquiry` | Bearer |
| POST | `/api/ecommerce/payment-links` | Bearer |
| POST | `/api/ecommerce/payment-links/cancel` | Bearer |

### Subscription APIs
| Method | Endpoint | Auth |
|--------|----------|------|
| POST | `/api/acceptance/subscription-plans` | Bearer |
| GET | `/api/acceptance/subscription-plans` | Bearer |
| PUT | `/api/acceptance/subscription-plans/{id}` | Bearer |
| POST | `/api/acceptance/subscription-plans/{id}/suspend` | Bearer |
| POST | `/api/acceptance/subscription-plans/{id}/resume` | Bearer |
| POST | `/api/acceptance/subscriptions/{id}/suspend` | Bearer |
| POST | `/api/acceptance/subscriptions/{id}/resume` | Bearer |
| POST | `/api/acceptance/subscriptions/{id}/cancel` | Bearer |
| GET | `/api/acceptance/subscriptions/{id}` | Bearer |
| PUT | `/api/acceptance/subscriptions/{id}` | Bearer |
| GET | `/api/acceptance/subscriptions/{id}/last-transaction` | Bearer |
| GET | `/api/acceptance/subscriptions/{id}/transactions` | Bearer |
| GET | `/api/acceptance/subscriptions/{id}/card-tokens` | Bearer |
| POST | `/api/acceptance/subscriptions/{id}/delete-card` | Bearer |
| POST | `/api/acceptance/subscriptions/{id}/change-primary-card` | Bearer |
| POST | `/api/acceptance/subscriptions/{plan_id}/register_webhook` | Bearer |

## Payment Methods Reference

| Method | Integration Type | Regions | Refund | Void |
|--------|-----------------|---------|--------|------|
| Cards (Visa/MC/Amex/MADA/OmanNet) | card | All | Yes | Yes |
| Mobile Wallets (Vodafone Cash, Orange Cash, e& money) | mobile_wallet | Egypt | Yes | No |
| StcPay | stc_pay | KSA | Yes | No |
| BNPL (Valu, Tabby, Tamara, Souhoola, Sympl, +10 more) | valu/tabby/tamara/... | EGY/KSA/UAE | No | No |
| Apple Pay | apple_pay | All | Yes | Yes |
| Google Pay | google_pay | KSA/UAE/Oman | Yes | Yes |
| Bank Installments | card | Egypt | No | No |
| Kiosk (Aman, Masary) | kiosk | Egypt | No | No |

## Official SDKs (from PaymobAccept GitHub)

| Language | Package | Install |
|----------|---------|---------|
| Python | `paymob` | `pip install --upgrade paymob` |
| Node.js | `paymob-node` | `npm install paymob-node` |
| PHP | `paymob/paymob-php` | `composer require paymob/paymob-php` |
| Java | `paymob-java` | (Maven/Gradle) |
| Flutter | `flutter_sdk` | Flutter pub |
| React Native | `paymob-reactnative-sdk` | npm |

## Test Credentials

| Type | Value |
|------|-------|
| Visa (success) | `4987654321098769` / any expiry / CVV 123 |
| Mastercard (success) | `5123456789012346` / 01/39 / CVV 123 |
| Visa (3DS) | `4532650100000003` / any expiry / any CVV |
| Generic Visa | `4111111111111111` / 01/39 / CVV 123 |
| Mobile Wallet | Any Egyptian phone number, OTP: `123456`, MPin: `123456` |

## E-Commerce Plugins (Official)

WooCommerce, Magento 2, OpenCart, Shopify, Odoo, PrestaShop, WHMCS, CS-Cart, ZenCart, Joomla, Bagisto, OsCommerce, Drupal, Staah — all available under the PaymobAccept GitHub org.

## Common Errors

| Code | Meaning | Fix |
|------|---------|-----|
| 401 | Invalid credentials or test/live mismatch | Verify secret key matches integration ID environment |
| 406 | Amount mismatch | Sum of `items[].amount` does not equal top-level `amount` |
| 422 | Missing required fields | All `billing_data` fields required; fill with "NA" |
| 404 | Resource not found in region | Check ID exists in the region you are querying |
| HMAC fail | Wrong field order or wrong hash | Use SHA-512, verify 20-field concatenation order |

## Pitfalls

- **Test vs Live mismatch.** Secret key MUST match the integration IDs (test key → test integration IDs). Paymob has no separate sandbox URL — test and live credentials both hit the same base URL.
- **Amount in cents.** Always integer in smallest currency unit. 100 EGP = 10000. A float like 100.00 will be rejected.
- **All billing_data fields are mandatory.** Every single field must be present. Use `"NA"` as placeholder.
- **Auth header format must be `"Token skl_..."`** — not `"Bearer"`, not in request body.
- **HMAC is SHA-512 only.** Never SHA-256. The 20-field order is strict and documented above.
- **Void works ONLY for same-day transactions.** After midnight, use refund instead.
- **Kiosk payments cannot be refunded.**
- **`notification_url` must be publicly accessible.** Use ngrok for local dev.
- **`merchant_order_id` (from `special_reference`) must be unique per transaction.**
- **Auth/Capture:** Amounts not captured within 14 days are automatically voided.

## Verification

After setting up a Paymob integration, verify the entire flow works:

1. Create an intention (check for 200 with `client_secret`)
2. Open the Unified Checkout URL in a browser (check the page loads with payment methods)
3. Complete a test card payment (test card `5123456789012346`)
4. Verify the `notification_url` received a POST callback with `"success": true`
5. Validate the HMAC on the received callback
6. Confirm the browser redirects to `redirection_url` after payment
7. Test a refund: `POST /api/acceptance/void_refund/refund` with the transaction ID
8. Switch to live credentials when ready — same code, just change the `Secret Key` and `Integration ID`s
