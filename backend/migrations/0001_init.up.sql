-- 0001: base extensions. Phase 1 adds users, tenants, memberships, audit_log.
CREATE EXTENSION IF NOT EXISTS pgcrypto; -- gen_random_uuid(), field encryption helpers
CREATE EXTENSION IF NOT EXISTS citext;   -- case-insensitive text (emails, names in lookups)
