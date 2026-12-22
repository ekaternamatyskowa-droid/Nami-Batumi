-- Rollback for the KBZhU / pieces feature. Drops only the five new columns;
-- no other data in menu_items is touched. Redeploy the previous frontend first
-- (or at least before running this), otherwise the site's SELECT will fail
-- on the missing columns.
BEGIN;
ALTER TABLE menu_items
  DROP COLUMN IF EXISTS calories,
  DROP COLUMN IF EXISTS protein,
  DROP COLUMN IF EXISTS fat,
  DROP COLUMN IF EXISTS carbs,
  DROP COLUMN IF EXISTS pieces_count;
COMMIT;
