# Yaksha: specification

**Version:** 0.3 (draft for Harsha's approval)
**Date:** 9 Dec 2026
**Source:** `docs/HANDOVER.md` plus Harsha's answers on 9 Dec 2026
**Status:** v0.3 is the basis for building. Harsha started Phase 0 on 9 Dec 2026; the open items in §14 are still open. Changes are recorded in `docs/CHANGELOG.md`.

Items marked **[ASSUMPTION]** are my defaults where nothing was decided yet. Items marked **[OPEN]** need an answer from Harsha. Both are listed together in §14.

---

## 1. Product summary

Yaksha is a paid, multi-tenant mobile app (Android + iOS) where a family or a business keeps its records in one place: vehicles, loans, investments, properties, taxes, documents, reminders, and later business inventory, billing, sales and attendance. An AI chat assistant answers questions about that data as a premium feature, for example "When is my next EMI?" or "What's due for the Altroz this month?".

Harsha's family is the first pilot tenant. The family areca plate unit is the first business tenant.

## 2. Decisions (confirmed 9 Dec 2026)

| # | Decision | Status |
|---|---|---|
| D1 | Flutter app (Android + iOS) + Go API in the existing `Yaksha` monorepo | Confirmed |
| D2 | Firebase Auth used **only** for phone OTP. The Go API verifies the Firebase ID token. All data lives in Postgres behind the Go API | Confirmed |
| D3 | **Document storage is a pluggable provider chosen per space**: Yaksha object storage (default) or Google Drive (the admin's/owner's for shared spaces, the member's own for personal spaces), falling back to Yaksha storage. Users never need a Google account. Design in §7 | Confirmed (v0.2) |
| D4 | Phasing: Phase 1 = core + vehicles + documents + reminders + history + subscription plumbing. Phase 2 = loans, investments, properties, taxes, **AI assistant**, **Kannada**. Phase 3 = business. Family is the pilot | Confirmed (AI and Kannada placed in v0.3) |
| D5 | First business is the **family areca plate unit**. Bills must be **GST tax invoices** | Confirmed |
| D6 | One app under Harsha's brand, many subscribers (option A). White-label config kept so a branded store copy can be built later (option B) | Confirmed in chat |
| D7 | Plans: Family / Family+ / Business, **prices TBD**. Pilot family is free | Confirmed (placeholders) |
| D8 | Store billing (Google Play Billing, Apple IAP) through RevenueCat | Recommended, see §10 |
| D9 | GitHub Actions builds signed APK/AAB and iOS builds. Secrets only in GitHub Secrets / env vars | Agreed |
| D10 | **Hosting: everything on Google Cloud, Mumbai (`asia-south1`)**: Cloud Run (Go API + jobs), Cloud SQL for Postgres, Cloud Storage (Yaksha storage), in the same project as Firebase | Confirmed (v0.3) |
| D11 | **i18n from day one**: no hard-coded UI strings. English at launch of Phase 1, **Kannada in Phase 2** | Confirmed (v0.3) |
| D12 | **App ID** `in.askyaksha.app` (Android applicationId + iOS bundle ID). Dev build: `in.askyaksha.app.dev` ("Yaksha Dev"), registered in Firebase project `yaksha-dev` | Confirmed (9 Dec 2026) |
| D13 | **Firebase `yaksha-dev`** stays on the free Spark plan (phone auth with test numbers) until the first GCP deploy; upgrade to Blaze then. Phase 0 runs locally until that point | Confirmed (9 Dec 2026) |

## 3. Users, tenants and access

### 3.1 Concepts
- **User**: one person, identified by a verified phone number. One login, any number of tenants.
- **Tenant**: either a **Family** or a **Business**. A user can belong to several, for example their own family plus the areca unit. The app has a tenant switcher.
- **Space** (inside a Family tenant):
  - **Shared**: visible to and editable by every family member.
  - **Personal**: visible only to the member who owns it.
- **Business tenant**: a single shared space. What a person can see and do depends on their role.

Every record has `tenant_id`, `space` (`shared` | `personal`) and `owner_user_id`. Every query filters on tenant and on access: shared records for members, personal records only for their owner.

### 3.2 Roles
| Tenant | Role | Can |
|---|---|---|
| Family | **Admin** (creator, can be several) | Everything a member can, plus invite/remove members, manage subscription, choose the shared space's storage / connect their Drive to it, restore archived items |
| Family | **Member** | View/edit all shared items, full control of own personal items, choose storage for own personal space / connect own Drive |
| Business | **Owner** | Everything, including billing settings, GSTIN, staff management |
| Business | **Manager** | Inventory, billing, sales, attendance; no subscription/GST settings |
| Business | **Staff** | Mark own attendance; other rights as the owner grants **[ASSUMPTION]** |

### 3.3 Invites
An admin or owner invites someone by phone number. The person sees the invite the first time they log in with that number and accepts it. **[ASSUMPTION]** Invites expire after 7 days.

### 3.4 Moving an item between spaces
A member can move their personal item to shared, or a shared item they created back to personal. The move is logged. **[ASSUMPTION]**

## 4. Modules

All modules sit on a common **module framework**: each module registers its record types, its reminder rules, the fields the AI may read, and its screens. Adding a module should mean adding one backend package and one app feature folder, plus migrations. No edits to core code.

### 4.1 Vehicles (Phase 1)
- Add, edit and **retire** any number of vehicles. Retired vehicles stay in history.
- Fields: name, make, model, variant, fuel, registration no., type (car / bike / scooter / commercial / other), where kept, primary users, purchase date, current odometer, notes.
- **Maintenance tasks**, each with an interval in km and/or months (whichever comes first). Created from **templates per vehicle type** (config file, editable per vehicle).
- **Service log**: date, odometer, tasks done, parts, cost (₹), workshop/vendor, warranty, notes, documents.
- **Odometer updates**: quick entry. Next-due is recalculated.
- **Status per task**, as in the sheet prototype: *Not logged* / *OK* / *Due soon* / *Overdue*.
  - Next due date = last done date + interval months.
  - Next due km = last done km + interval km.
  - Due soon: within the lead time (default 30 days, or **[ASSUMPTION]** 500 km).
- **Recurring compliance**: PUC (6 months), insurance (12 months), road tax where applicable. Each has its expiry date and a document.
- **Idle-vehicle task**: weekly "start and drive 20+ min" for vehicles marked as rarely used.

Default templates (config):
| Applies to | Task | Interval |
|---|---|---|
| All | PUC | 6 months |
| All | Insurance renewal | 12 months |
| All | Tyre pressure check | 1 month |
| All | Brake fluid | 24 months |
| Bikes | Chain lube | 500 km |
| Rarely used | Start and drive 20+ min | 1 week |
| Per model | General service | per model (see seed data §12) |

### 4.2 Loans / debts (Phase 2)
Lender, type, principal, interest rate, EMI amount, EMI day, start/end date, outstanding (entered or calculated), account no. (masked), documents. EMI reminders. Payment log. Family totals in the shared space; personal loans stay private.

### 4.3 Investments (Phase 2)
Type (FD, RD, mutual fund, shares, PPF, NPS, gold, insurance policy, other), institution, amount invested, current value (entered by hand), start/maturity date, nominee, documents. Maturity and premium reminders. **[ASSUMPTION]** No live market prices in v1.

### 4.4 Properties (Phase 2)
Name, type, address, ownership (names), purchase details, khata/survey no., documents, **property tax per property** (amount, due date, receipt), rent details if let out.

### 4.5 Taxes (Phase 2)
One calendar of tax dues across modules: property tax (from properties), vehicle tax (from vehicles), income-tax dates (ITR due date, advance tax instalments) per person in their personal space. Payment receipts attach as documents.

### 4.6 Documents (Phase 1)
See §7 (storage providers, versions, Archive). Any record can have documents attached. A document can also stand alone (Aadhaar, PAN, certificates).

**Aadhaar**: Yaksha stores **only the last 4 digits** of an Aadhaar number as a data field (e.g. `XXXX XXXX 1234`). The full number is never stored in Postgres, logs or AI context; the full card exists **only as an uploaded document**. The app rejects a full 12-digit number typed into any Aadhaar field.

### 4.7 Reminders (Phase 1)
- Created by modules from due dates/kms (service due, PUC, insurance, EMI, taxes, maturities).
- A user gets reminders for **their personal items + shared items** in every tenant they belong to.
- Channels: push notification (Firebase Cloud Messaging) and in-app list. **[ASSUMPTION]** No SMS/WhatsApp in v1 (cost).
- Lead times are configurable (defaults in config, overridable per tenant and per item): e.g. 30 days, 7 days, on the day, and overdue every 7 days.
- Actions: mark done (opens a log entry), snooze, dismiss for this cycle.
- A backend job computes due reminders daily. km-based items use the last known odometer.
- **Time zone**: each user has a time zone (set from the phone on login, editable; default `Asia/Kolkata`). Due dates and "on the day" reminders are worked out in **the recipient's** time zone, so two members of one family in different countries each get the reminder in their own morning.
- **Quiet hours**: default **10pm–7am** in the user's time zone, editable per user (or turned off). A push that falls in quiet hours is held and sent when quiet hours end. It still appears in the in-app list at once.

### 4.8 History and versions (Phase 1, core)
- **Audit log**: every write records who, when, tenant, record, action, old value and new value (JSON). Read-only in the app: "History" on every record, visible to whoever can see that record.
- **Activity feed** for family admins shows **shared-space records only**. Members' personal items, and changes to them, never appear in the admin feed or anywhere else outside the owner's view. In a business tenant (one shared space) the owner's feed covers the whole tenant.
- **No hard deletes**: delete = archive. Archived items can be restored by an admin/owner (or by the owner of a personal item).
- **Versions**: editing a record keeps the previous version (via the audit log). Replacing a document keeps the old file as an earlier version.
- **Account deletion** (store and DPDP requirement, §11) is the only case where data is truly erased, after a grace period.

### 4.9 AI assistant (premium, Phase 2, covering every module built by then, and growing with later modules)
- Chat that answers questions about the tenant's data, using only the records the asking user can see.
- Read-only in v1: it answers and links to records, but does not change data. **[ASSUMPTION]**
- Uses the Claude API from the Go backend, through tools that call the same access-checked queries as the app. Data is never shared across tenants.
- Available on Family+ and Business plans.

### 4.10 Business module (Phase 3): areca plate unit
- **Inventory**: raw material (areca sheath), finished goods by product/size (plates, bowls, by size), stock in/out, low-stock alert.
- **Customers and suppliers**: name, phone, address, **GSTIN**, state.
- **Billing**: **GST tax invoices**: business GSTIN, invoice number series per financial year, HSN code per product, taxable value, CGST+SGST (same state) or IGST (other state) chosen from place of supply, totals in words, PDF to share on WhatsApp. Credit notes. Payment status (paid / partial / due).
- **Sales**: sales register and reports (day/month, by customer, by product), GST summary for filing (GSTR-1-style export as Excel/CSV). **[OPEN]** E-invoicing / e-way bill: needed only above certain turnover; confirm turnover.
- **Staff attendance**: daily present / absent / half day, marked by manager or by staff on their phone; monthly summary. Wages/payroll are **out of v1** (§13); the monthly summary can be exported for wage calculation outside the app.
- **Branding**: business logo and details on invoices and reports.

## 5. Configurability
- **Code-level config** (YAML in `backend/config/`): vehicle task templates, reminder lead times, document categories, plan limits, GST rates/HSN list.
- **In-app overrides** per tenant and per item where it makes sense (task intervals, lead times).
- **Languages (i18n)**: every UI string comes from Flutter localisation files (ARB, `flutter_localizations`/`intl`) from the first screen. No hard-coded text. Dates, numbers and ₹ amounts are formatted by locale (Indian digit grouping, e.g. ₹1,25,000). Server-generated text (push messages, invoice PDFs) also uses message keys plus the user's language. English at Phase 1; **Kannada added in Phase 2**.
- **White-label config** (`app/brand/<brand>/`): app name, bundle/application ID, logo, icons, colours, splash, support email, privacy policy URL. One brand ("Yaksha") at launch.

## 6. Architecture

```
Flutter app ──HTTPS + Firebase ID token──▶ Go API ──▶ Postgres
     │                                       ├──▶ StorageProvider ─┬─▶ Yaksha object storage (default)
     │                                       │                     └─▶ Google Drive API (per-space option)
     └─ Firebase Auth (phone OTP)            ├──▶ FCM (push)
                                             ├──▶ RevenueCat webhooks (subscriptions)
                                             └──▶ Claude API (assistant)
```

- **App** (`app/`): Flutter, Riverpod for state **[ASSUMPTION]**, offline read cache of the last data seen. Writes need a connection in v1 **[ASSUMPTION]**.
- **API** (`backend/`): Go. The existing skeleton uses Fiber; keep it. REST + JSON, versioned `/v1`. Middleware: verify Firebase token, then load the user, tenant and role, then check access.
- **Database**: Postgres. Every tenant table has `tenant_id`. Postgres **row-level security** enforces tenant isolation as a second line of defence behind the API checks. Soft-delete via `archived_at`. Audit log table written in the same transaction as each change.
- **Jobs**: reminder computation and push sending (respecting time zones and quiet hours), subscription sync, weekly storage health check (missing Drive files, revoked tokens). Run as Cloud Run jobs triggered by Cloud Scheduler.
- **Hosting (D10)**: Google Cloud, Mumbai (`asia-south1`). **Cloud Run** for the Go API and jobs, **Cloud SQL for PostgreSQL** for the database, **Cloud Storage** for Yaksha storage, Secret Manager for runtime secrets. Same Google Cloud project as Firebase. Separate `dev` and `prod` projects.
- **Infra** (`infra/`): Docker Compose for local dev (Postgres + a local S3-compatible store), SQL migrations (golang-migrate), deployment config for Cloud Run.
- **Backups and recovery**:
  - **From Phase 1 (pilot)**: automated **daily Cloud SQL backups** (kept 30 days **[ASSUMPTION]**), plus a **restore test**: a documented script restores the latest backup into a scratch instance and runs checks (row counts, latest audit entry). Run monthly and after every schema change, with the result recorded in `docs/`.
  - **Before launch (Phase 4)**: **point-in-time recovery** enabled (Cloud SQL transaction-log retention, 7 days **[ASSUMPTION]**), and a PITR restore tested once.
  - Yaksha storage: Cloud Storage object versioning on, so an overwritten or deleted object can be recovered.

## 7. Document storage (D3)

### 7.1 Pluggable storage providers
Document storage sits behind one backend interface (`StorageProvider`: put, get, move to archive, list versions, health check). Each **space** picks a provider. Adding another provider later (OneDrive, Dropbox, the customer's own S3) means writing one more implementation, with no changes to the modules.

| Provider | What it is | Who connects it |
|---|---|---|
| **Yaksha storage** (default) | Yaksha's own object storage, files private per tenant | Nobody: always available |
| **Google Drive** | A Google account's Drive, `drive.file` scope | The account holder, once, server-side |

### 7.2 Which provider a space uses
| Space | Default | Optional | Who chooses |
|---|---|---|---|
| Family **shared** | Yaksha storage | **The admin's Google Drive** | An admin |
| Family **personal** | Yaksha storage | **The member's own Google Drive** | That member, for their own personal space only |
| Business (one shared space) | Yaksha storage | **The owner's Google Drive** | The owner |

- **Fallback**: if a space is set to Drive but no Drive is connected, or the connection is broken (token revoked, quota full), the upload goes to **Yaksha storage**, and the user sees a note and a "Reconnect Drive" prompt. An upload never fails just because Drive is unavailable.
- **Privacy**: personal documents go only to Yaksha storage or to the member's *own* Drive, never to the admin's Drive. This resolves the earlier privacy question.
- **Pilot family**: shared space → Harsha's (admin) Google Drive; personal space → each member's own Google Drive.

### 7.3 How upload and download work (all providers)
1. Users never need a Google login to use Yaksha. The app always uploads to the **Go API**. The API checks access, picks the space's provider, and writes the file there. Downloads also go through the API (streamed, or a short-lived signed URL for Yaksha storage).
2. **Connecting Drive**: in Settings, "Connect Google Drive" opens Google's OAuth consent screen once. The backend stores the refresh token encrypted, per connection (`drive_connections`: user, tenant, space, Google account email, status). Scope is **`drive.file`** only, so Yaksha sees only files it created and avoids Google's restricted-scope security assessment.
3. **Layout** (same in every provider): `Yaksha/<Tenant>/<Shared|Personal-<member>>/<Module>/<Record>/file`, with an `Archive/` folder next to the current files. In Yaksha storage this is an object-key prefix; in Drive these are real folders.
4. **Versions + Archive** (same in every provider): replacing a document writes the new file, then **moves the old file into the record's `Archive/` folder**, renamed with version and date (e.g. `PUC_v1_2026-06-09.pdf`). Archiving a document also moves it to `Archive/`. Nothing is hard-deleted.
5. **Postgres holds metadata only**: document, versions, and for each version its provider, the provider's file ID/key, name, type, size, checksum, uploader, and time. Each version remembers where it lives, so mixed history (for example v1 in Yaksha storage, v2 in Drive) works.

### 7.4 Changing providers and disconnecting
- Switching a space's provider affects **new uploads only**. Existing files stay where they are and remain readable. **[ASSUMPTION]** A "move existing files to the new provider" action comes later, not in Phase 1.
- Disconnecting Drive: new uploads fall back to Yaksha storage. Files already in that Drive show "Unavailable: Drive disconnected" until it's reconnected. Yaksha never deletes files from anyone's Drive.
- If someone deletes or moves a file inside Drive itself, Yaksha shows "File missing in Drive" (detected on open and by a weekly health check).
- When the admin who connected the shared Drive leaves the family, the shared space falls back to Yaksha storage for new uploads, and the other admins are asked to connect a Drive.

### 7.5 Things to know
- Drive storage uses the connected account's Google quota (15 GB free). Yaksha storage counts against the plan's storage limit (§10).
- Google OAuth app verification is needed before public launch (privacy policy, domain, demo video), even for `drive.file`.
- Yaksha storage backend: **Google Cloud Storage, Mumbai** (D10), accessed through an S3-compatible client so it can be swapped later. Encrypted at rest, private bucket, per-tenant key prefix, object versioning on.

## 8. Data model (outline)

Core: `users` (incl. time zone, language, quiet hours), `tenants`, `memberships` (user, tenant, role), `invites`, `audit_log`, `documents`, `document_versions` (with provider + file ID per version), `space_storage_settings`, `drive_connections`, `reminders`, `reminder_rules`, `notification_devices`, `subscriptions`, `ai_conversations`.
Vehicles: `vehicles`, `odometer_readings`, `maintenance_tasks`, `service_logs`, `service_log_items`.
Phase 2: `loans`, `loan_payments`, `investments`, `properties`, `property_taxes`, `tax_dues`.
Phase 3: `products`, `stock_movements`, `parties`, `invoices`, `invoice_lines`, `payments`, `staff`, `attendance`.

Common columns on module tables: `id (uuid)`, `tenant_id`, `space`, `owner_user_id`, `created_at/by`, `updated_at/by`, `archived_at/by`.

## 9. Phases and milestones

| Phase | Scope | Done when |
|---|---|---|
| **0. Foundations** | Repo layout, CI (signed APK), Docker dev env, migrations, GCP `dev`/`prod` projects in Mumbai (Cloud Run, Cloud SQL, Cloud Storage), Firebase, white-label config, i18n scaffolding | APK builds in CI and installs on a phone, showing login; API deployed to Cloud Run `dev` |
| **1. Family core + vehicles** | OTP login, family tenant, invites, shared/personal spaces, vehicles, service log, odometer, task status, documents (Yaksha storage + Google Drive providers, per-space choice), reminders + push (time zones, quiet hours), audit log/history/archive, shared-only admin activity feed, subscription plumbing (pilot free), account deletion, daily backups + tested restore | Harsha's family uses it for the four vehicles instead of the sheet |
| **2. Finance, property, AI, Kannada** | Loans, investments, properties, property tax, tax calendar; **AI assistant** over all family modules; **Kannada UI** | Family EMIs, properties and tax dues tracked with reminders; AI answers the handover's example questions; app usable in Kannada |
| **3. Business** | Business tenant, roles, inventory, parties, GST invoices, sales reports, attendance (no payroll) | Areca unit issues GST invoices from the app for one month |
| **4. Launch** | Store listings, pricing test, privacy policy, OAuth verification, DPDP review, **point-in-time recovery enabled and tested** | App live on Play Store and App Store with paid plans |

During the pilot, the APK is shared with the family directly (CI artifact or Firebase App Distribution).

## 10. Subscriptions
- RevenueCat with Google Play Billing and Apple IAP. The backend receives RevenueCat webhooks and stores entitlement per **tenant** (whoever pays, usually the admin, covers the tenant).
- Plans (names, member counts and storage limits are placeholders, prices TBD):
  | Plan | For | Includes | Yaksha storage |
  |---|---|---|---|
  | Family | 1 family, up to N members | All family modules, reminders, documents | **5 GB** |
  | Family+ | Family | Family + AI assistant (from Phase 2), more members | **25 GB** |
  | Business | 1 business tenant | Business module + AI | **50 GB** |

  Storage in a connected Google Drive does not count against these limits. Near the limit, the app warns at 80% and suggests connecting Drive. At 100%, new uploads to Yaksha storage are blocked; nothing is removed.
- Monthly and yearly, with a **14-day free trial** (handled by the stores' introductory offer). Pilot tenants get a free entitlement set by an admin flag in the backend.

## 11. Compliance, privacy and security
- **Privacy policy** and terms (needed for both stores and Google OAuth verification).
- **In-app account deletion**: removes the user from tenants and erases their personal-space data and their files in Yaksha storage after a 30-day grace period **[ASSUMPTION]**. Files in their own Google Drive belong to them and stay there; Yaksha deletes its stored token and the Drive link. If they had connected the shared Drive, the shared space falls back as in §7.4. Shared family records they edited stay, with their name kept in the audit log as "former member". (Confirmed v0.3.)
- **DPDP Act 2023**: consent screen at sign-up stating purpose; data export on request; deletion on request; a grievance contact.
- **Security**: TLS everywhere; Postgres encryption at rest; Drive refresh tokens (one per connection) and sensitive fields (bank/loan account numbers, PAN) encrypted at the application level; per-tenant and per-user checks in the API + RLS; rate limits on OTP and API; audit log; no secrets in the repo.
- **Aadhaar**: only the last 4 digits are stored as data; the full card only as a document (§4.6). Full numbers are kept out of logs, audit values and AI prompts.
- **Personal-space privacy**: personal items never appear in admin views, the activity feed, family totals or the AI answers given to other members (§4.8).
- **Backups**: daily backups with a tested restore from Phase 1; point-in-time recovery before launch (§6).
- **Costs to check before launch**: Firebase phone-auth SMS pricing, Cloud Run + Cloud SQL, Cloud Storage per GB, Claude API usage per AI user (sets the Family+ price floor).
- **Accounts Harsha must create**: Google Play Console, Apple Developer Program, Firebase/Google Cloud project (also used for Drive OAuth), RevenueCat.

## 12. Pilot seed data (Harsha's family)

| Vehicle | Reg. | Kept at | Used by | Service interval | Other |
|---|---|---|---|---|---|
| Tata Altroz XZ 1.2 petrol | KA17MB4763 | Davanagere (from mid-Dec 2026) | Harsha on visits, hired drivers | 15,000 km / 12 months | Tyres 32 PSI (35 loaded); rarely used |
| Mahindra XUV 3XO | TBD | Davanagere | Dad | 10,000 km / 12 months (confirm in booklet) | |
| Triumph Scrambler 400X | TBD | Bengaluru | Harsha | 16,000 km / 12 months | Valve check 32,000 km |
| Bajaj Pulsar NS200 | TBD | Davanagere | Harsha on visits | 5,000 km | Rarely used |

Pilot storage: shared space → Harsha's Google Drive; personal spaces → each member's own Google Drive (Yaksha storage until they connect).

First service-log entry: 09-Dec-2026, Altroz, battery replaced: Amaron Duro EF100D23R, serial CEI3944A109792, ₹6,480, Sri Vinayaka Batteries, warranty 48 months (24 free + 24 pro-rata).

## 13. Out of scope for v1
Web app; bank/SMS auto-import of transactions; live market prices; SMS/WhatsApp reminders; AI that edits data; separate white-label store apps (option B); offline editing; **wages/payroll**; languages other than English and Kannada.

## 14. Open questions and assumptions to confirm

**Open:**
1. **Remaining requirements**: any modules or features not listed yet?
2. **GST**: annual turnover of the areca unit (decides whether e-invoicing / e-way bills are needed).

**Assumptions (say if any are wrong):**
Invites expire in 7 days · members can move items between personal and shared · business staff only mark attendance by default · due-soon = 30 days / 500 km · push + in-app reminders only · investments valued by hand · AI is read-only · changing storage provider affects new uploads only (no file migration in Phase 1) · daily backups kept 30 days, PITR window 7 days · default time zone `Asia/Kolkata` · Riverpod · writes need a connection · deletion grace period 30 days.
