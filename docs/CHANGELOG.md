# Changelog

Requirement and design changes, newest first.

## 2026-12-09 (Phase 0 started)
- **Phase 0 started on SPEC v0.3**. Why: Harsha asked to continue Phase 0 locally. §14 open items remain open.
- **App ID `in.askyaksha.app`**, dev flavor `in.askyaksha.app.dev` (D12). Why: Harsha's choice; permanent once published.
- **Firebase `yaksha-dev`** created on the Spark plan with phone auth and a test number; Blaze upgrade only when deploying to GCP (D13). Why: Harsha's decision, no billing until needed.
- **Fiber v3** (v3.7) instead of the old skeleton's v2. Why: v3 is the current stable release; nothing depended on v2.
- **Firebase config is passed at build time** (`--dart-define-from-file`, git-ignored `config/firebase.<env>.json`), not via the Gradle google-services plugin. Why: keeps Firebase config out of git (CLAUDE.md) while builds still work without it.

## 2026-12-09 (SPEC v0.3)
Harsha's review of v0.2, plus answers to the open questions.
- **Admin activity feed shows shared-space records only**, never members' personal items (§4.8, §11). Why: protects personal-space privacy.
- **AI assistant moved from Phase 1 to Phase 2**, covering all family modules (§4.9, §9, D4). Why: Harsha's decision. Keeps Phase 1 smaller.
- **Aadhaar: only the last 4 digits stored as data**; the full card only as an uploaded document; full numbers rejected in input and kept out of logs and AI (§4.6, §11). Why: reduces sensitive-data risk.
- **Backups**: daily Cloud SQL backups with a tested restore from Phase 1; point-in-time recovery enabled and tested before launch; Cloud Storage object versioning (§6, §9, §11). Why: Harsha's requirement.
- **Reminders use each user's time zone**, default quiet hours 10pm–7am, held pushes sent when quiet hours end (§4.7). Why: Harsha's requirement.
- **i18n-ready from day one**, Kannada UI in Phase 2 (D11, §5, §9). Why: Harsha's decision.
- **Hosting decided**: Google Cloud Mumbai: Cloud Run + Cloud SQL Postgres + Cloud Storage (D10, §6, §7.5). Why: Harsha's answer.
- **Storage limits (placeholders)**: Family 5 GB / Family+ 25 GB / Business 50 GB of Yaksha storage; Drive doesn't count (§10). Why: Harsha's answer.
- **Free trial**: 14 days (§10). Why: Harsha's answer.
- **Account deletion** confirmed as written in v0.2 (§11). Why: Harsha's answer.
- **Payroll out of v1**; attendance summary is exportable (§4.10, §13). Why: Harsha's answer.
- Open questions left: remaining requirements; areca unit turnover (e-invoicing / e-way bills).

## 2026-12-09 (SPEC v0.2)
- **Document storage is now a pluggable provider chosen per space** (§7 rewritten; D3, roles, architecture, data model, Phase 1, plans, deletion and seed data updated). Shared space → Yaksha object storage (default) or the admin's/owner's Google Drive. Personal space → Yaksha storage (default) or the member's own Google Drive (each user connects their own account, server-side, `drive.file`). If no Drive is connected or the connection is broken, uploads fall back to Yaksha storage. Versions + `Archive/` folder work the same in every provider; each version records its provider. Why: Harsha's decision. It fixes the privacy problem of personal documents sitting in the admin's Drive, and removes the dependency on any Google account.
- **Pilot storage**: shared → Harsha's Drive; personal → each member's own Drive. Why: Harsha's decision.
- **New open question**: Yaksha storage backend (proposed Google Cloud Storage, Mumbai) and per-plan storage limit. The "admin sees personal docs in Drive" question is closed.

## 2026-12-09 (SPEC v0.1)
- **Created `docs/SPEC.md` v0.1** from `docs/HANDOVER.md`. Why: CLAUDE.md requires an approved spec before app code.
- **Confirmed backend**: Firebase Auth for phone OTP only; Go API + Postgres for all data. Why: Harsha's answer to open question 1.
- **Documents stored in Google Drive**, not object storage (overrides handover recommendation #4). The tenant admin connects Drive once, the API uploads with `drive.file` scope. Why: Harsha's choice. Users never need a Google account: the app uploads to the Go backend, which saves to the family admin's / business owner's Drive (one-time server-side Google connection). Old versions are moved to an `Archive` folder. Why: Harsha clarified the design. Open point: the admin can see members' personal documents in Drive.
- **Confirmed phasing**: Phase 1 core + vehicles, Phase 2 finance/property/taxes, Phase 3 business. Family is the pilot. Why: Harsha confirmed.
- **Business module**: first business is the family areca plate unit; GST tax invoices required. Why: Harsha's answer.
- **Pricing**: plan names Family / Family+ / Business kept as placeholders, prices TBD, pilot free. Why: Harsha's answer.
