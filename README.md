# SellFlow AI

An end-to-end conversational commerce and order-fulfillment automation system built on **WhatsApp Cloud API**, **n8n**, **Supabase (PostgreSQL)**, **Google Gemini**, **Paystack**, and **Telegram**.

SellFlow AI lets customers browse inventory, manage carts, reserve stock atomically, pay via Paystack, check order status and history, recover abandoned checkouts, and escalate to a human operator without overselling, losing payment events, or hallucinating prices.

---

## System Architecture

![SellFlow AI System Overview](assets/architecture/system-overview.png)

* **Webhook Adapter and AI Routing (`WF-00`, `WF-01`)**: Ingests and normalizes incoming WhatsApp webhooks, deduplicates retries, maintains conversation state, classifies user intent with Google Gemini, and routes messages to the right downstream workflow.
* **Product Search, Cart and Atomic Checkout (`WF-02`, `WF-03`)**: Searches the catalog against live stock levels, manages shopping carts, and reserves variant stock inside PostgreSQL transactions before generating a Paystack checkout link.
* **Payment Verification, Order Tracking and Recovery (`WF-04A`, `WF-04B`, `WF-05A`)**: Verifies Paystack webhook signatures, commits reserved inventory on confirmed payment, serves live order status and history, and runs a scheduled sweeper to release expired reservations and recover dropped chats.
* **Support and Merchant Operations (`WF-05B`, `WF-06`)**: Handles FAQs and human escalation, while giving the business owner live Telegram commands (`/orders`, `/sales`, `/dispatch`, `/complete`) that push real-time status updates (`Paid`, `Dispatched`, `Completed`) back to WhatsApp.

---

## Workflows (9 Total)

| Workflow | Responsibility |
| :--- | :--- |
| **WF-00** | WhatsApp webhook adapter and message handling |
| **WF-01** | Receptionist, AI intent classification, and routing |
| **WF-02** | Product search and live stock checking |
| **WF-03** | Cart, checkout, and stock reservation |
| **WF-04A** | Paystack payment verification and inventory commitment |
| **WF-04B** | Order status and history |
| **WF-05A** | Expired stock reservations and chat recovery |
| **WF-05B** | FAQs and human escalation |
| **WF-06** | Business-owner Telegram operations |

---

## Database and Concurrency Design

Built on **12 Supabase (PostgreSQL) tables**, **9 indexes**, and **3 custom PL/pgSQL functions** designed to maintain data integrity and prevent overselling through database-level stock reservations and row locking.

### Tables (12)
* `Businesses`
* `Customers`
* `Conversations`
* `Messages`
* `Products`
* `Product variants`
* `Carts`
* `Cart items`
* `Orders`
* `Order items`
* `Inventory reservations`
* `Payments`

### PL/pgSQL Functions (3)
* `reserve_variant_stock`: Temporarily reserves available stock during checkout to prevent double-selling.
* `commit_order_inventory`: Permanently commits reserved inventory after Paystack payment verification.
* `release_expired_reservations`: Releases stock holds from expired or abandoned checkouts so inventory returns to available supply.

| Database Schema | PL/pgSQL Functions |
| :---: | :---: |
| ![Database Schema](assets/architecture/database-schema.png) | ![Database Functions](assets/architecture/database-functions.png) |

---

## Workflow and Live Demo Showcase

### Core Automation Workflows

| Router and Intent (`WF-01`) |
| :---: |
| ![WF-01 Router and Intent](assets/screenshots/wf-01-router-intent.jpg) |

| Search and Checkout (`WF-02` / `WF-03`) |
| :---: |
| ![WF-02 and WF-03 Search and Checkout](assets/screenshots/wf-02-wf-03-search-checkout.png) |

| Payment and Sweeper (`WF-04A` / `WF-05A`) |
| :---: |
| ![WF-04A and WF-05A Payment and Sweeper](assets/screenshots/wf-04a-wf-05a-payment-sweeper.jpg) |

### Live WhatsApp End-to-End Flows

| Browse and Cart | Checkout and Paystack Link | Order Cancellation | AI Guardrails |
| :---: | :---: | :---: | :---: |
| ![WhatsApp Browse and Cart](assets/screenshots/whatsapp-browse-cart.jpg) | ![WhatsApp Checkout Paystack](assets/screenshots/whatsapp-checkout-paystack.jpg) | ![WhatsApp Order Cancel](assets/screenshots/whatsapp-order-cancel.jpg) | ![WhatsApp Guardrails](assets/screenshots/whatsapp-guardrails.jpg) |

### Operations, Fulfillment and Escalation

<table>
  <tr>
    <th>Telegram Ops Result (<code>WF-06</code>)</th>
    <th>Telegram Ops Workflow (<code>WF-06</code>)</th>
  </tr>
  <tr>
    <td rowspan="3" align="center" valign="middle">
      <img src="assets/screenshots/wf-06-telegram-ops-result.jpg" alt="WF-06 Telegram Ops Result" />
    </td>
    <td align="center">
      <img src="assets/screenshots/wf-06-telegram-ops-workflow.jpg" alt="WF-06 Telegram Ops Workflow" />
    </td>
  </tr>
  <tr>
    <th>WhatsApp Status Notifications</th>
  </tr>
  <tr>
    <td align="center">
      <img src="assets/screenshots/whatsapp-status-notifications.jpg" alt="WhatsApp Status Notifications" />
    </td>
  </tr>
</table>

| Telegram Human Escalation | AI Guardrails Showcase |
| :---: | :---: |
| ![Telegram Human Escalation](assets/screenshots/telegram-human-escalation.jpg) | ![AI Guardrails Showcase](assets/screenshots/ai-guardrails-showcase.png) |


| Telegram Human Escalation | AI Guardrails Showcase |
| :---: | :---: |
| ![Telegram Human Escalation](assets/screenshots/telegram-human-escalation.jpg) | ![AI Guardrails Showcase](assets/screenshots/ai-guardrails-showcase.png) |

---

## Security and Configuration Notes

* **Database Access and Multi-Tenancy**: `database/schema.sql` does not currently enable PostgreSQL Row Level Security (RLS). While database access is restricted through the backend automation layer, tenant isolation via RLS policies should be enabled before deploying this schema as shared multi-tenant production infrastructure.
* **Webhook Verification**: Incoming payment events are verified against Paystack webhook signatures before any inventory commitment or order confirmation occurs.
* **Secrets Management**: API keys, webhook secrets, and database credentials are excluded from version control and configured through environment variables and n8n credentials.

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

---

## Access and Demonstration

SellFlow AI is a privately maintained project. This repository showcases its architecture, workflow documentation, database design, and implementation screenshots.

The complete implementation and deployment configuration are not publicly available. For a project walkthrough or technical discussion, please get in touch.

---

## Contact

**Ayoola Peter Olamilekan**
* GitHub: [Oppy001](https://github.com/Oppy001)
* LinkedIn: linkedin.com/in/peter-ayoola-61079a28a/
