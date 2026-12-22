# SellFlow AI

Production-grade conversational commerce and order-fulfillment automation built on **WhatsApp Cloud API**, **n8n**, **Supabase (PostgreSQL)**, **Google Gemini**, **Paystack**, and **Telegram**.

SellFlow AI lets customers browse inventory, manage carts, reserve stock atomically, pay via Paystack, receive automated order status updates, cancel orders, and escalate to a human operator without overselling, losing payment events, or hallucinating prices.

---

## System Architecture

![SellFlow AI System Overview](assets/architecture/system-overview.png)

* **Event Ingestion and Routing (`WF-01`)**: Normalizes incoming WhatsApp webhooks, deduplicates retries, maintains session state, and routes intents via Google Gemini.
* **Catalog, Cart and Atomic Checkout (`WF-02`, `WF-03`)**: Queries live inventory, manages shopping carts, and reserves stock inside PostgreSQL transactions before generating a Paystack checkout link.
* **Payment Verification and Recovery (`WF-04a`, `WF-05a`)**: Verifies Paystack webhook signatures, finalizes paid orders, and runs a scheduled sweeper to release expired stock holds from abandoned checkouts.
* **Operations and Fulfillment (`WF-06`, Notifications, Escalation)**: Runs merchant fulfillment commands (`/orders`, `/sales`, `/dispatch`, `/complete`) via Telegram, pushes real-time status updates (`Paid`, `Dispatched`, `Completed`) back to WhatsApp, and escalates complex queries to human operators.

---

## Workflows (9 Total)

| Workflow | Responsibility |
| :--- | :--- |
| **WF-01** | WhatsApp webhook ingestion, deduplication, intent classification, and routing |
| **WF-02** | Product search, catalog browsing, and cart management |
| **WF-03** | Atomic stock reservation and Paystack checkout link generation |
| **WF-04a** | Paystack webhook signature verification and order confirmation |
| **WF-05a** | Scheduled sweeper to expire unpaid holds and restore available stock |
| **WF-06** | Telegram Ops Bot (`/orders`, `/sales`, `/dispatch`, `/complete`) |
| **Escalation** | Human handoff notifications and live agent takeover via Telegram |
| **Guardrails** | Strict catalog/pricing grounding and prompt-injection / off-topic rejection |
| **Notifications** | Automated order status updates (`Paid`, `Dispatched`, `Completed`) pushed to WhatsApp |

---

## Database and Concurrency Design

Built on **12 Supabase (PostgreSQL) tables** covering catalog, inventory, carts, orders, payments, sessions, audit logs, and escalation tickets, backed by **3 custom PL/pgSQL functions** to handle atomic stock reservation, expiration release, and idempotent payment verification under concurrent traffic.

| Database Schema | PL/pgSQL Functions |
| :---: | :---: |
| ![Database Schema](assets/architecture/database-schema.png) | ![Database Functions](assets/architecture/database-functions.png) |

---

## Workflow and Live Demo Showcase

### Core Automation Workflows

| Router and Intent (`WF-01`) | Search and Checkout (`WF-02` / `WF-03`) | Payment and Sweeper (`WF-04a` / `WF-05a`) |
| :---: | :---: | :---: |
| ![WF-01 Router and Intent](assets/screenshots/wf-01-router-intent.jpg) | ![WF-02 and WF-03 Search and Checkout](assets/screenshots/wf-02-wf-03-search-checkout.jpg) | ![WF-04a and WF-05a Payment and Sweeper](assets/screenshots/wf-04a-wf-05a-payment-sweeper.jpg) |

### Live WhatsApp End-to-End Flows

| Browse and Cart | Checkout and Paystack Link | Order Cancellation | AI Guardrails |
| :---: | :---: | :---: | :---: |
| ![WhatsApp Browse and Cart](assets/screenshots/whatsapp-browse-cart.jpg) | ![WhatsApp Checkout Paystack](assets/screenshots/whatsapp-checkout-paystack.jpg) | ![WhatsApp Order Cancel](assets/screenshots/whatsapp-order-cancel.jpg) | ![WhatsApp Guardrails](assets/screenshots/whatsapp-guardrails.jpg) |

### Operations, Fulfillment and Escalation

| Telegram Ops Workflow (`WF-06`) | Telegram Ops Result (`WF-06`) | WhatsApp Status Notifications |
| :---: | :---: | :---: |
| ![WF-06 Telegram Ops Workflow](assets/screenshots/wf-06-telegram-ops-workflow.jpg) | ![WF-06 Telegram Ops Result](assets/screenshots/wf-06-telegram-ops-result.jpg) | ![WhatsApp Status Notifications](assets/screenshots/whatsapp-status-notifications.jpg) |

| Telegram Human Escalation | AI Guardrails Showcase |
| :---: | :---: |
| ![Telegram Human Escalation](assets/screenshots/telegram-human-escalation.jpg) | ![AI Guardrails Showcase](assets/screenshots/ai-guardrails-showcase.png) |

---

## Roadmap

* **Merchant Web Dashboard**: V1 uses the Telegram Ops Bot (`WF-06`) to validate order fulfillment, sales reporting, and state transitions end-to-end with zero frontend bottleneck. The next phase migrates these operations into a dedicated web dashboard for a cleaner, more professional merchant workspace backed by the exact same PostgreSQL database and n8n automation backbone.

---

## Tech Stack

* **Orchestration:** n8n (self-hosted via Docker)
* **Database:** Supabase (PostgreSQL + custom PL/pgSQL)
* **AI / NLP:** Google Gemini API
* **Messaging:** WhatsApp Cloud API (Meta) and Telegram Bot API
* **Payments:** Paystack (checkout initialization + webhook verification)
