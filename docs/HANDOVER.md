# Yaksha: handover from Claude chat (9 Dec 2026)

This file captures everything Harsha and Claude agreed in a chat on 9 Dec 2026, so work can continue in Claude Code.
**Status: requirements are still being collected. Do not write app code until Harsha approves a spec built from this file.**

---

## 1. What Yaksha is now

Yaksha started as an AI chat app (repo `HARSHA2000/Yaksha`, only a day-01 skeleton: Go Fiber `/health` API + default Flutter template).
It is being restarted as a **paid, multi-tenant family + business management app**, with the AI chat as a premium feature
("When is my next EMI?", "What's due for the Altroz this month?", "Total family loan outstanding?").

Origin: it began as a vehicle-maintenance tracker for Harsha's own vehicles, then grew.

## 2. Requirements so far (Harsha's words, consolidated)

### Accounts and access
- Login per person with **phone number + OTP**.
- **Family space**: shared items visible to all family members (family vehicles, family properties, family debts, family documents).
- **Personal space**: each person's own debts, properties, investments; private to that person.
- **Everyone in the family can edit** shared items (e.g. dad marks a service done, uploads a new PUC).
- **Separate business ("industry") login/workspace** with its own staff.

### Modules
- **Vehicles**: add/edit/retire any number of vehicles (not hard-coded). Maintenance tasks by km and/or months, service log, PUC every 6 months, insurance renewal + papers.
- **Loans / debts**: EMIs, lender, outstanding, end date.
- **Investments**.
- **Properties**, including **property tax per property**.
- **Taxes**: property tax, vehicle tax, income-tax dates.
- **Documents**: attach to any item. Harsha originally asked for Google Drive; see decision 4.
- **Business module**: inventory, billing, sales, staff attendance.
- More modules will be added as Harsha remembers them. Design must make adding a module easy.

### Reminders
- Per logged-in user: EMIs, vehicle maintenance, tax payments, renewals. A user gets reminders for their personal items plus shared family items.

### History
- **Change log** of what changed, who changed it, when, with old and new values.
- **Keep old versions** for reference (documents and records). Nothing hard-deleted; archive/soft-delete with restore.

### Configurability
- Defaults (task templates per vehicle type, reminder lead times, etc.) configurable **at code level** (config files), and editable in-app where it makes sense.

### Commercial
- **White-label**: app name, logo, colours, bundle ID from config.
- Publish on **Google Play and Apple App Store** as a **paid subscription app**, monthly/yearly renewal, so Harsha earns from it.
- APK must be shareable with family to install directly during the pilot.

## 3. Decisions and recommendations so far

| # | Topic | Status |
|---|---|---|
| 1 | **Stack**: Flutter (Android + iOS from one codebase) + Go backend, in the existing Yaksha monorepo | Recommended; matches existing repo |
| 2 | **Backend**: Firebase Auth for phone OTP only; Go API + Postgres for all data, multi-tenancy, permissions, audit log, reminders, AI | Recommended ("middle path"); not yet confirmed by Harsha |
| 3 | **Earlier choice in chat**: Firebase Firestore for data + Drive for docs, everyone edits | Superseded by #2 once scope became multi-tenant paid SaaS; confirm with Harsha |
| 4 | **Documents**: phone-OTP users have no Google account, so Drive uploads don't fit. Store in object storage (Firebase Storage / S3-compatible / Azure Blob) with per-tenant access; optional backup to owner's Drive | Recommended; confirm |
| 5 | **Business model**: Option A (one app under Harsha's brand, many subscribers) first. Plans like Family / Family+ / Business. Business tier priced higher. "In-app branding" (customer logo on invoices/reports) instead of separate store apps | Recommended; Harsha asked "which is better economically" and got this answer |
| 6 | True white-label store copies (option B) only later for large clients: Apple guideline 4.2.6 requires template apps to be published from the **client's own** developer account | Noted |
| 7 | **Subscriptions** via store billing (Google Play Billing / Apple IAP), likely through RevenueCat | Recommended |
| 8 | **Phasing**: Phase 1 = auth, tenants (family/personal), vehicles, documents, reminders, history, subscription plumbing. Phase 2 = loans, investments, properties, taxes. Phase 3 = business module. Harsha's family is the first pilot tenant | Proposed; awaiting confirmation |
| 9 | **CI/CD**: GitHub Actions builds signed APK (and iOS on macOS runners); secrets (signing key, Firebase config) in GitHub Secrets, never in code | Agreed in principle |
| 10 | Fresh start: clear the repo (keep old skeleton in git history) and lay out `app/`, `backend/`, `infra/`, `docs/`, `.github/` | Harsha wants to start fresh under the same name |

## 4. Open questions for Harsha

1. Confirm backend choice (#2) and documents storage (#4).
2. Business module: for which business (e.g. the family areca plate unit)? Does billing need **GST invoices**?
3. Confirm phasing (#8) and that the family is the pilot.
4. Pricing / plan names (to test later).
5. Remaining requirements Harsha hasn't listed yet.

## 5. Compliance and store requirements to design for
- Privacy policy; **in-app account deletion** (required by both stores).
- India **DPDP Act 2023**: storing other people's financial data → consent, purpose limitation, deletion on request.
- Security: encryption at rest and in transit, strict per-tenant and per-user access checks, audit log, no secrets in repo.
- OTP SMS costs money beyond free tier; confirm current Firebase pricing before launch.
- Accounts Harsha must create: Google Play Console, Apple Developer Program, Firebase/Google Cloud, RevenueCat.

## 6. Pilot data (Harsha's own family; use as seed/test data)

Vehicles:
| Vehicle | Kept at | Used by | Key intervals |
|---|---|---|---|
| Tata Altroz XZ 1.2 petrol (KA17MB4763) | Davanagere from mid-Dec 2026 | Harsha on visits, hired drivers on trips | Service 15,000 km / 12 months; tyres 32 PSI (35 loaded) |
| Mahindra XUV 3XO | Davanagere | Dad, regularly | Service 10,000 km / 12 months (confirm in booklet) |
| Triumph Scrambler 400X | Bengaluru (with Harsha) | Harsha | Service 16,000 km / 12 months; valve check 32,000 km |
| Bajaj Pulsar NS200 | Davanagere | Harsha on visits | Service 5,000 km |

Every vehicle: chain lube every 500 km (bikes), tyre pressure monthly, brake fluid every 24 months, PUC every 6 months, insurance yearly.
Vehicles that sit unused (Altroz, NS200): weekly "start and drive 20+ min" task.

First service-log entry: 09-Dec-2026, Altroz, battery replaced with Amaron Duro EF100D23R (serial CEI3944A109792), ₹6,480, Sri Vinayaka Batteries, 48-month warranty (24 free + 24 pro-rata).

A working prototype of this schedule exists as a Claude Sheet ("Vehicle Maintenance Tracker"): status = Not logged / OK / Due soon (≤30 days) / Overdue, next due = last done + interval (months and km).

## 7. How Harsha likes to work
- Wants to approve the spec before code.
- Prefers phased delivery and seeing progress early.
- Will keep adding requirements; keep a living spec in `docs/SPEC.md` and record every change in `docs/CHANGELOG.md`.
