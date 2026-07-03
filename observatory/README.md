# observatory

Long-term reference documents, analytics queries, and reports.

## What goes here

Anything you'd want to refer back to for performance reviews, project retrospectives,
or ongoing monitoring: saved SQL queries, Redash/Datadog exports, burn-down charts,
productivity analyses, and project design docs.

## Tracked vs personal

By default, files in `observatory/` are personal (gitignored).

To opt a file in, use the `.shared.` suffix (e.g. `queries/team-sla.shared.sql`).
See top-level `README.md` § Conventions for details.

## Subdirs

- `queries/` — SQL queries (Redash exports, ad-hoc analytics)
- `reports/` — Exported reports, CSVs, and data snapshots
