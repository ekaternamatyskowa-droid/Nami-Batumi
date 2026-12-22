-- ============================================================
-- NAMI — KBZhU + pieces count on menu_items
-- STEP 1 of 2: add columns (safe, additive, idempotent).
-- Run in Supabase SQL Editor. Existing rows are NOT modified:
-- every new column is NULL until step 2 fills it, and a NULL
-- value simply hides the corresponding UI element.
-- All nutrition values are per WHOLE ROLL (not per 100 g).
-- Rollback: nutrition_rollback.sql
-- ============================================================
BEGIN;

ALTER TABLE menu_items
  ADD COLUMN IF NOT EXISTS calories     NUMERIC(6,1) DEFAULT NULL CHECK (calories >= 0),
  ADD COLUMN IF NOT EXISTS protein      NUMERIC(5,1) DEFAULT NULL CHECK (protein  >= 0),
  ADD COLUMN IF NOT EXISTS fat          NUMERIC(5,1) DEFAULT NULL CHECK (fat      >= 0),
  ADD COLUMN IF NOT EXISTS carbs        NUMERIC(5,1) DEFAULT NULL CHECK (carbs    >= 0),
  ADD COLUMN IF NOT EXISTS pieces_count SMALLINT     DEFAULT NULL CHECK (pieces_count > 0);

COMMIT;

-- The existing RLS policy ("is_available = TRUE") is row-level, so the new
-- columns are readable by the site's anon key without any policy change.
