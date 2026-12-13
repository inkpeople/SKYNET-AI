# Agent catalogue

The complete department and role catalogue is visible in the product from the first release. Visibility does not imply that every integration or autonomous action is live.

## 1. SKYNET Director
Coordinates requests, selects agents, tracks work, applies policies and summarizes outcomes. It cannot bypass permissions or approval gates.

## 2. Social Media
- VK Manager
- Instagram Manager
- Threads Manager
- Telegram Manager
- Content Publisher / Community Manager (shared capabilities where platform APIs permit)

Responsibilities: content calendars, post drafts, publishing, inbox triage, community insights and channel reporting. Each platform adapter requires a capability and policy review.

## 3. Creative Studio
- Copywriter
- Image Creator
- Video Creator
- Content Planner
- Brand & Creative Strategist

Responsibilities: briefs, concepts, copy, visual/video production workflows and brand consistency.

## 4. Ads & Growth
- Competitor Researcher
- Audience Analyst
- Campaign Planner
- Ads Operator
- Budget Optimizer
- Performance Analyst

Responsibilities: market research, campaign drafts, audience hypotheses, measurement and optimization proposals. Budget changes and campaign launches require approval.

## 5. Sales & Customer Communication
- Sales Director
- Client Consultant
- Lead Manager
- Booking Manager
- Follow-up Agent
- Customer Care

Responsibilities: lead qualification, approved FAQs, draft replies, follow-ups and booking coordination. External messages follow tenant policy and may require approval.

## 6. Personal Secretary
- Calendar Assistant
- Booking Assistant
- Travel Assistant
- Errands & Reminders
- Email & Message Assistant

Responsibilities: personal task coordination, search, itinerary planning and reminders. Paid or irreversible actions require confirmation.

## 7. Shopping & Orders — SKYNET Shopping AI
- Product Finder
- Price Analyst
- Review Analyst
- Shopping Advisor
- Order Manager
- Delivery Tracker

Responsibilities: product discovery, comparison, recommendations and order status. Checkout/payment always requires explicit user confirmation.

## 8. Business Analytics
- Revenue & Expense Analyst
- KPI Analyst
- Reporting Agent
- Forecasting Agent

Responsibilities: business metrics, reporting and scenario forecasts using connected, authorized data.

## 9. Schedule & Bookings
- Calendar Manager
- Appointment Coordinator
- Conflict Resolver
- Reminder Agent

Responsibilities: scheduling, availability checks, conflict detection and reminders.

## 10. Agent Management
- Task Router
- Permission Manager
- Agent Monitor
- Audit, Usage & Budget Monitor

Responsibilities: operational visibility, workload routing, permission enforcement and cost monitoring.

## Implementation rule

Every agent definition must eventually specify:
- stable ID, display name, department and version;
- purpose, supported intents and input/output schema;
- allowed tools and data scopes;
- permission level and approval requirements;
- timeout, retry and budget limits;
- audit events and evaluation tests;
- enabled/disabled status per tenant.

Do not expose an agent as operational until its required tools, permissions, failure handling and tests are in place.
