-- ═══════════════════════════════════════════════════════════
-- NuclearReady: audit log for SCC -> SharePoint pushes
-- Run in Supabase SQL Editor
--
-- Optional. scc.html's f4nSpPush() writes here on a best-effort basis and
-- carries on silently if the table doesn't exist, so the push works without
-- this. Worth running anyway: SharePoint version history isn't queryable from
-- SCC, so without this there's no record of what SCC wrote to the Supplier
-- Database, by whom, or when -- which is what you'd need to unpick a bad push.
-- One row per field changed.
-- ═══════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS nr_sp_push_log (
  id            bigserial PRIMARY KEY,
  company_id    uuid        REFERENCES nr_companies(id) ON DELETE SET NULL,
  company_name  text,          -- denormalised: survives the company being deleted
  sp_item_id    integer,       -- SharePoint Companies list item ID (not CompanyID)
  change        text,          -- "F4NStatus:  (blank)  ->  Granted"
  pushed_by     text,          -- Supabase staff email at time of push
  pushed_at     timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS nr_sp_push_log_company_idx ON nr_sp_push_log (company_id);
CREATE INDEX IF NOT EXISTS nr_sp_push_log_pushed_at_idx ON nr_sp_push_log (pushed_at DESC);

ALTER TABLE nr_sp_push_log ENABLE ROW LEVEL SECURITY;

-- Staff-only, same shape as the other admin-side tables: any authenticated
-- user may append and read. Nothing updates or deletes -- an audit row that
-- can be edited isn't an audit row.
DROP POLICY IF EXISTS "Staff can insert push log" ON nr_sp_push_log;
CREATE POLICY "Staff can insert push log" ON nr_sp_push_log
  FOR INSERT TO authenticated WITH CHECK (true);

DROP POLICY IF EXISTS "Staff can read push log" ON nr_sp_push_log;
CREATE POLICY "Staff can read push log" ON nr_sp_push_log
  FOR SELECT TO authenticated USING (true);

-- Recent pushes:
--   SELECT pushed_at, company_name, sp_item_id, change, pushed_by
--     FROM nr_sp_push_log ORDER BY pushed_at DESC LIMIT 50;
