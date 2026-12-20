# SellFlow AI

A modular WhatsApp conversational commerce and customer support system built with **n8n**, **Supabase (PostgreSQL)**, **WhatsApp Cloud API**, **Paystack**, **Google Gemini**, and **Telegram**.

## Workflows

| File | Description |
| :--- | :--- |
| `wf-00-...json` |Whatsapp adapter |
| `wf-01-...json` | Inbound webhook router & intent classifier |
| `wf-02-product-search-live-stock.json` | Product search with live variant stock checks |
| `wf-03-cart-checkout-reservation.json` | Cart management, delivery fee resolution, 30-min stock hold & Paystack init |
| `wf-04a-payment-confirmation-webhook.json` | Paystack HMAC-verified webhook, atomic stock commit & receipts |
| `wf-04b-order-status-tracker.json` | Order status, history & spend tracker |
| `wf-05a-expiry-sweeper.json` | Scheduled sweeper that releases expired holds & auto-resumes stale chats |
| `wf-05b-faq-human-escalation.json` | Store FAQ responder & human handoff with Telegram alerts |
| `wf-06-owner-telegram-ops.json` | Owner Telegram bot (`/orders`, `/sales`, `/dispatch`, `/complete`, `/resume`) |

## Quick Setup

1. Run `database/schema.sql` in your Supabase SQL Editor to create all tables, indexes, and stock reservation functions (`reserve_variant_stock`, `commit_order_inventory`, `release_expired_reservations`).
2. Import all JSON files from `workflows/` into n8n.
3. Replace these placeholders with your own values:
   - `"id": "REPLACE_WITH_CREDENTIAL_ID"` — bind your n8n credentials (Postgres, Gemini, Paystack, Meta WhatsApp, Telegram).
   - `REPLACE_WITH_PAYSTACK_SECRET_KEY` — in `WF-04A` (`Compute Paystack HMAC`).
   - `REPLACE_WITH_PHONE_NUMBER_ID` — in `WF-04A` (`Send WhatsApp Receipt`) and `WF-06` (`Send Customer WhatsApp Alert`).
   - `REPLACE_WITH_TELEGRAM_ID` — in `WF-05B` (`Alert Owner on Telegram`).
   - `PASTE_YOUR_TELEGRAM_CHAT_ID` — in `WF-06` (`Parse Command`), or store `owner_telegram_chat_id` in Supabase `businesses.settings`.
   - `@yourdomain.com` — fallback customer email domain in `WF-03` (`Initialize Paystack Checkout`).
4. Copy `.env.example` to `.env` if you run supporting scripts locally (never commit `.env`).
