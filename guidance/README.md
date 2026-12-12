# Guidance Content — Source of Truth

## Active source

`Documentation/Seed-Guidance.sql` is the **canonical, active** guidance content for
ReVive. It seeds exactly 10 rows (Low 3, Medium 3, High 4) into `dbo.Guidance`.

The database schema and `GuidanceService` support only these fields:

- `RiskLevel` (`Low`, `Medium`, `High`)
- `Category` (max 50)
- `Title` (max 100)
- `Content` (max 1000)
- `DisplayOrder`

The endpoint returns the current user's latest assessment risk level and filters
optionally by `category` (case-insensitive). See `Documentation/Flutter-API-Integration.md`
for the HTTP contract.

## Seeding behavior

The SQL script is **insert-only and idempotent**:

- It checks `IF NOT EXISTS` for each canonical `(RiskLevel, DisplayOrder)` pair.
- It never updates, deletes, or truncates existing rows.
- It does not change the schema or run migrations.
- Re-running it on a correctly seeded database inserts zero rows.

There is no unique constraint on `(RiskLevel, DisplayOrder)`, so the script does
not detect or remove duplicate rows that may have been inserted manually. Run it
serially.

## Inactive future design (do not execute)

The following files describe a richer, feature-aware guidance model that is **not
implemented** and **not executed** by any seed:

- `guidance/guidance_seed.json` — 40 items with `priority`, `conditions`, and
  `is_active`; describes a max-6 selection behavior.
- `guidance/burnout_guidance_plan.md` — feature-aware selection plan.

Activating that design would require a separate, approved change covering schema,
entities, service logic, endpoint behavior, and content review. Until then, these
files must be left unchanged and must not be treated as active content.

## Content review

The current text is general wellbeing information only. It is not medical advice,
diagnosis, or an emergency service, and it must be reviewed by the product/content
owner before production use. The `High` level intentionally includes a `safety`
row at `display_order = 0`.
