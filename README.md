<div align="center">

# 🏦 Paymob Integration Skill

**Your AI-powered Paymob payment gateway expert — Intention API, HMAC, Subscriptions, Saved Cards, and everything in between.**

[![Claude](https://img.shields.io/badge/Claude-Ready-8A2BE2?logo=claude)](https://claude.ai)
[![ChatGPT](https://img.shields.io/badge/ChatGPT-Optimized-74AA9C?logo=openai)](https://chat.openai.com)
[![Gemini](https://img.shields.io/badge/Gemini-Compatible-4285F4?logo=google)](https://gemini.google.com)
[![MIT License](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Paymob](https://img.shields.io/badge/Paymob-Official-FF6600?logo=data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iMjQiIGhlaWdodD0iMjQiIHZpZXdCb3g9IjAgMCAyNCAyNCIgZmlsbD0ibm9uZSIgeG1sbnM9Imh0dHA6Ly93d3cudzMub3JnLzIwMDAvc3ZnIj48cGF0aCBkPSJNMTIgMkM2LjQ4IDIgMiA2LjQ4IDIgMTJzNC40OCAxMCAxMCAxMCAxMC00LjQ4IDEwLTEwUzE3LjUyIDIgMTIgMnptMCAxOGMtNC40MSAwLTgtMy41OS04LThzMy41OS04IDgtOCA4IDMuNTkgOCA4LTMuNTkgOC04IDh6IiBmaWxsPSIjZmY2NjAwIi8+PC9zdmc+)](https://paymob.com)

**Supports: Egypt · Saudi Arabia · UAE · Oman**

</div>

---

A comprehensive AI assistant skill that turns any LLM (Claude, Hermes, ChatGPT, Gemini) into a Paymob payment integration expert. Works across **Node.js, Python, PHP, .NET, Ruby, Java, Flutter, React Native**, and all major frontend frameworks.

## 📦 What's Included

| Feature | Coverage |
|---------|----------|
| ✅ **Intention API** | Create, update, retrieve payment intentions — the *only* official flow |
| ✅ **Unified Checkout** | Redirect-based PCI-compliant checkout |
| ✅ **Pixel SDK** | Embedded JS checkout with full customization |
| ✅ **HMAC Validation** | All 3 types (transaction POST/GET, card token, subscription) — SHA-512 only |
| ✅ **Post-Payment** | Refund, void, capture, transaction inquiry |
| ✅ **Subscriptions** | Plans (7–360 days), lifecycle management, card management, webhooks |
| ✅ **Saved Cards** | CIT (customer-initiated with CVV) and MIT (merchant-initiated without CVV) |
| ✅ **Quick Links** | Generate and cancel payment links |
| ✅ **Auth/Capture** | Authorization-only payments with delayed capture |
| ✅ **Split Features** | Split amount (marketplace) and split payment (multiple cards) |
| ✅ **Convenience Fees** | Percentage, fixed, or combined; card-specific and wallet fees |
| ✅ **47+ API Endpoints** | Complete reference with exact request/response schemas |
| ✅ **Test Credentials** | Working test card numbers, wallet credentials, and OTPs |
| ✅ **SDK References** | Python, Node.js, PHP, Java, Flutter, React Native |
| ✅ **E-Commerce Plugins** | WooCommerce, Magento, Shopify, OpenCart, and 10+ more |

## 🚀 Quick Start

### Use As System Prompt / Custom Instructions

Just copy the entire contents of `skills/paymob-integration/SKILL.md` into your AI assistant's system prompt or custom instructions.

Or clone this repository and point your AI tool to the skill file:
```bash
git clone https://github.com/LogNinja-00/paymob-integration-skill.git
# Then configure your AI tool to load skills/paymob-integration/SKILL.md
```

### Use It

Just ask naturally — the skill activates automatically when you mention Paymob:

```
"Integrate Paymob card payments in my Next.js app"
"Add Vodafone Cash wallet to my Laravel backend"
"My Paymob HMAC validation keeps failing — here's my code..."
"Set up Paymob subscriptions with Python/FastAPI"
"Create a refund for transaction 12345"
```

## 🧠 What It Knows

### The Intention Flow (Core)

```mermaid
sequenceDiagram
    Your App->>Paymob API: POST /v1/intention/ (amount, items, billing_data)
    Paymob API-->>Your App: { id, client_secret }
    Your App->>Browser: Redirect to Unified Checkout or render Pixel SDK
    Browser->>Paymob Checkout: Customer pays
    Paymob Checkout->>Your Backend: POST callback + HMAC SHA-512
    Paymob Checkout->>Browser: GET redirect to redirection_url + HMAC
```

**Key rules enforced by the skill:**
- `amount` is always in cents (EGP 50.00 → `5000`)
- All `billing_data` fields required — use `"NA"` for unused fields
- `Authorization: Token ***` header — never `Bearer`, never in body
- HMAC is **SHA-512 only** — never SHA-256
- Test and live credentials use the **same base URL**

### Regional Base URLs

| Region | Base URL |
|--------|----------|
| 🇪🇬 Egypt | `https://accept.paymob.com` |
| 🇸🇦 Saudi Arabia | `https://ksa.paymob.com` |
| 🇦🇪 UAE | `https://uae.paymob.com` |
| 🇴🇲 Oman | `https://oman.paymob.com` |

### All 47 API Endpoints

| Category | Endpoints |
|----------|-----------|
| **Intention** | `POST /v1/intention/`, `PUT /v1/intention/{cs}`, `GET /v1/intention/element/{pk}/{cs}/` |
| **Post-Payment** | `POST .../void_refund/refund`, `POST .../void_refund/void`, `POST .../capture`, `GET .../transactions/{id}` |
| **Management** | `POST /api/auth/tokens`, `POST .../orders/transaction_inquiry`, `POST .../payment-links`, `POST .../payment-links/cancel` |
| **Subscriptions** | Plans CRUD + suspend/resume, Subscriptions lifecycle + card management + webhook registration **(18 endpoints)** |

## 📚 Structure

```
paymob-integration-skill/
├── README.md                  ← This file
├── LICENSE                    ← MIT License
├── skills/
│   └── paymob-integration/
│       └── SKILL.md           ← The actual skill (full Paymob documentation)
├── .hermes-plugin/
│   └── plugin.json            ← Hermes Agent manifest
├── scripts/
│   └── test-paymob-flow.sh    ← Automated integration test script
└── references/
    └── changelog.md           ← Version history
```

## 🔧 Credentials You Need

| Credential | Where to Find It |
|-----------|-----------------|
| `Secret Key` (`sk_live_*` / `sk_test_*`) | Dashboard → Developers → API Keys |
| `Public Key` (`pk_live_*` / `pk_test_*`) | Dashboard → Developers → API Keys |
| `HMAC Secret` | Dashboard → Developers → HMAC |
| `API Key` (Base64) | Dashboard → Developers → API Keys |
| `Integration ID` (numeric) | Dashboard → Developers → Payment Integrations |

## 🧪 Test Credentials

| Type | Value |
|------|-------|
| Visa (success) | `4987654321098769` / any expiry / CVV 123 |
| Mastercard (success) | `5123456789012346` / expiry 01/39 / CVV 123 |
| Visa (3DS) | `4532650100000003` / any expiry / any CVV |
| Generic Visa | `4111111111111111` / expiry 01/39 / CVV 123 |
| Mobile Wallet OTP | `123456` |
| Mobile Wallet MPin | `123456` |

## 🐛 Troubleshooting

| Error | Most Likely Cause | Fix |
|-------|------------------|-----|
| `401 Unauthorized` | Wrong/expired secret key, or test key with live integration ID | Match environment |
| `406 Not Acceptable` | `items[].amount` sum ≠ top-level `amount` | Fix amounts |
| `422 Unprocessable` | Missing `billing_data` field | All fields required |
| `404 Not Found` | Wrong region or ID doesn't exist | Check region |
| HMAC mismatch | Wrong field order, or SHA-256 instead of SHA-512 | Use SHA-512 |
| Checkout not rendering | Wrong publicKey or clientSecret | Verify credentials |

## 🌐 Cross-Platform

This skill works with **any AI assistant** — Claude, ChatGPT, Gemini, Cursor, Windsurf, etc. Just paste the contents of `skills/paymob-integration/SKILL.md` into your system prompt or custom instructions.

## 🤝 Contributing

Contributions welcome! If Paymob releases new APIs or you have improvements:

1. Fork the repo
2. Create a branch (`git checkout -b feature/your-improvement`)
3. Update the skill as needed
4. Submit a Pull Request

## 📄 License

MIT — see [LICENSE](LICENSE) for details.

---

<div align="center">
Built with ❤️ for the MENA e-commerce ecosystem.
</div>
