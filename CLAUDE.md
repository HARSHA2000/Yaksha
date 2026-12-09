# Yaksha

Paid, multi-tenant family + business management app (vehicles, loans, investments, properties, taxes, documents, reminders, business inventory/billing/sales/attendance) with an AI chat assistant. White-label, Play Store + App Store, monthly/yearly subscriptions.

## Start here
- Read `docs/HANDOVER.md` first: full requirements, decisions, open questions and pilot data from the planning chat.
- Requirements are still being collected. Before writing app code, turn HANDOVER.md into `docs/SPEC.md` and get Harsha's approval.
- Record every requirement or design change in `docs/CHANGELOG.md` (date, what changed, why).

## Stack (confirmed in docs/SPEC.md v0.3; see README.md to run)
- `app/`: Flutter (Android + iOS), white-label config (name, logo, colours, bundle ID) per brand.
- `backend/`: Go API + Postgres. Multi-tenant (tenant = family or business), per-user private data, audit log, reminders, AI.
- Auth: phone number + OTP (Firebase Auth), verified by the Go API.
- `infra/`: Docker, migrations, deployment. `.github/`: CI that builds signed APK/iOS.

## Rules
- Never commit secrets (signing keys, Firebase config, API keys). Use GitHub Secrets / env vars.
- No hard deletes of user data: soft-delete/archive, and keep old versions of records and documents.
- Every write goes through the audit log (who, when, old value, new value).
- Every query is scoped by tenant and by the user's access (shared family vs personal).
- Build in phases (see HANDOVER.md §3, decision 8). Keep modules pluggable so new ones are easy to add.
