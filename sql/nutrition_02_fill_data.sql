-- ============================================================
-- NAMI — KBZhU + pieces count on menu_items
-- STEP 2 of 2: fill data for 29 products.
-- Run AFTER nutrition_01_add_columns.sql. Read-only checks: nutrition_03_verify.sql
--
-- WHAT IT DOES
--  * 29 products get calories / protein / fat / carbs (per WHOLE ROLL):
--      19 cold rolls, 7 baked rolls, 3 tempura/shawarma (Ruby + 2 shawarma rolls).
--  * Each product is located by name (name_en or name_ru, case-insensitive).
--    The two shawarma rolls are located by their CONFIRMED real names, exact
--    match on all three name fields at once (concat_ws), category 'tempura':
--      name_ru = name_en = name_ka = 'Shaurma-roll salmon' / 'Shaurma-roll shrimp'
--    In all cases the values are written ON THE MATCHED ROW, i.e. bound to its id. No sort_order / ordinal is used. No rows are
--    inserted, deleted or duplicated. Photos, names, prices, descriptions
--    and categories are never touched.
--  * pieces_count = 8 for every individual roll, NULL for shawarma rolls and sets.
--  * Caviar and Ignite are NOT in the list: no agreed figures yet, so their
--    KBZhU stay NULL (no bar on the site). Nothing is invented for them.
--
-- SAFETY
--  * Everything runs in one transaction. Pre-flight checks (each of the 29
--    must match EXACTLY ONE row; no row may be matched twice) and post-update
--    assertions (values and pieces correct) raise an error and ROLL BACK
--    everything if anything is off. Nothing is half-applied.
--  * Re-running the script is safe (idempotent).
--
-- CATEGORIES (as used by the site: MenuSection shows cold_rolls, tempura,
-- baked_rolls, sets, sauces). 'baked' / 'classic' / 'signature' etc. are legacy
-- values from the old schema and are NOT shown in the menu. The 8-piece rule
-- covers cold_rolls, baked_rolls and tempura, plus the 27 named non-shawarma
-- products wherever their category is. Sets and shawarma are forced to NULL.
--
-- NUMBERS: Solis, Sora, Velvet, Ruby and both shawarma rolls are approximate /
-- preliminary calculated values, not lab-confirmed.
-- ============================================================
BEGIN;

CREATE TEMP TABLE _nutr (
  key       TEXT PRIMARY KEY,   -- name_en / name_ru (or label for shawarma)
  shawarma  BOOLEAN NOT NULL,   -- TRUE = matched by exact concat_ws name (+ category 'tempura')
  kcal NUMERIC(6,1), p NUMERIC(5,1), f NUMERIC(5,1), c NUMERIC(5,1)
) ON COMMIT DROP;

INSERT INTO _nutr (key, shawarma, kcal, p, f, c) VALUES
  ('Blue Cheese', FALSE, 440, 20, 18, 49),
  ('Coast', FALSE, 639, 23.5, 34.9, 55),
  ('Coral', FALSE, 643, 35.1, 31.9, 51.2),
  ('Duo', FALSE, 621, 23.6, 35, 51.3),
  ('Elora', FALSE, 635, 29.5, 35, 48),
  ('Emerald', FALSE, 460, 28.5, 12.1, 58.8),
  ('Logoon', FALSE, 543, 30.5, 17.3, 64.1),
  ('Lumi', FALSE, 736, 38.9, 36.7, 55.4),
  ('Sakura', FALSE, 550, 23, 24, 61),
  ('Noir', FALSE, 594, 35, 29, 44.7),
  ('Nova', FALSE, 631, 34.9, 31.7, 48.8),
  ('Onyx', FALSE, 367, 34.4, 22.7, 5.5),
  ('Pearl', FALSE, 463, 30, 15.6, 47.9),
  ('Royale', FALSE, 535, 24.2, 25.6, 49.2),
  ('Shell', FALSE, 720, 41, 39, 45.3),
  ('Solar', FALSE, 365, 28.4, 10.8, 39.4),   -- updated figures (trout replaced with tuna)
  ('Sunset', FALSE, 770, 35, 49, 45),
  ('Zest', FALSE, 731, 24.1, 38.1, 68.8),
  ('Zuri', FALSE, 501, 32.8, 20.9, 44),
  ('Blase', FALSE, 980, 35.6, 72, 46.8),
  ('Ember', FALSE, 855, 52, 54, 48),
  ('Flame', FALSE, 1015, 43.8, 71.6, 52.5),
  ('Sail', FALSE, 776, 20.2, 54.2, 50.6),
  ('Solis', FALSE, 650, 35, 32, 55),   -- approximate (≈), calculated
  ('Sora', FALSE, 604, 31.8, 35.1, 39.7),   -- approximate (≈), calculated
  ('Velvet', FALSE, 774, 25.6, 45.8, 56.8),   -- approximate (≈), calculated
  ('Ruby', FALSE, 660, 29.2, 33.5, 58.8),   -- preliminary, calculated
  ('Shaurma-roll salmon', TRUE, 955, 41.9, 49.6, 83.6),   -- preliminary, calculated
  ('Shaurma-roll shrimp', TRUE, 924, 41.6, 46.5, 86);

-- key -> id of the matching menu_items row
CREATE TEMP TABLE _hits AS SELECT ''::TEXT AS key, id FROM menu_items WHERE FALSE;

INSERT INTO _hits (key, id)
SELECT r.key, m.id
  FROM _nutr r
  JOIN menu_items m
    ON ( NOT r.shawarma
         AND ( lower(trim(m.name_en)) = lower(r.key) OR lower(trim(m.name_ru)) = lower(r.key) ) )
    OR ( r.shawarma
         AND m.category = 'tempura'
         AND concat_ws('|', m.name_ru, m.name_en, m.name_ka) = concat_ws('|', r.key, r.key, r.key) );

-- ── Pre-flight: nothing is written if this fails ─────────────
DO $$
DECLARE problems TEXT := '';
        r RECORD;
BEGIN
  FOR r IN
    SELECT n.key, count(h.id) AS cnt
      FROM _nutr n LEFT JOIN _hits h ON h.key = n.key
     GROUP BY n.key HAVING count(h.id) <> 1
  LOOP
    problems := problems || format(E'\n  %s -> %s matching rows (expected 1)', r.key, r.cnt);
  END LOOP;

  FOR r IN SELECT id, count(*) AS cnt FROM _hits GROUP BY id HAVING count(*) > 1 LOOP
    problems := problems || format(E'\n  row %s matched by %s different products', r.id, r.cnt);
  END LOOP;

  IF problems <> '' THEN
    RAISE EXCEPTION E'Name mismatch, NOTHING was changed:%\nInspect: SELECT id, category, name_ru, name_en FROM menu_items ORDER BY category, sort_order;', problems;
  END IF;
END $$;

-- ── KBZhU, bound to the row id ───────────────────────────────
UPDATE menu_items m
   SET calories = n.kcal, protein = n.p, fat = n.f, carbs = n.c
  FROM _hits h
  JOIN _nutr n ON n.key = h.key
 WHERE m.id = h.id;

-- ── Pieces ───────────────────────────────────────────────────
-- (a) the 27 named non-shawarma products: 8, whatever their category
UPDATE menu_items m SET pieces_count = 8
  FROM _hits h JOIN _nutr n ON n.key = h.key
 WHERE m.id = h.id AND NOT n.shawarma;

-- (b) any other individual roll in the roll categories (e.g. Caviar, Ignite): 8
UPDATE menu_items
   SET pieces_count = 8
 WHERE category IN ('cold_rolls', 'baked_rolls', 'tempura')
   AND concat_ws(' ', name_ru, name_en, name_ka) !~* '(шаурм|Шаурм|shawarma|shaurma|Shaurma|შაურმ)';

-- (c) shawarma rolls and all sets: no pieces
UPDATE menu_items
   SET pieces_count = NULL
 WHERE category = 'sets'
    OR concat_ws(' ', name_ru, name_en, name_ka) ~* '(шаурм|Шаурм|shawarma|shaurma|Shaurma|შაურმ)'
    OR id IN (SELECT h.id FROM _hits h JOIN _nutr n ON n.key = h.key WHERE n.shawarma);

-- ── Post-update assertions: any failure rolls back everything ─
DO $$
DECLARE bad INT;
BEGIN
  SELECT count(*) INTO bad FROM _hits h JOIN _nutr n ON n.key = h.key
    JOIN menu_items m ON m.id = h.id
   WHERE m.calories IS DISTINCT FROM n.kcal OR m.protein IS DISTINCT FROM n.p
      OR m.fat IS DISTINCT FROM n.f OR m.carbs IS DISTINCT FROM n.c;
  IF bad <> 0 THEN RAISE EXCEPTION 'Assertion failed: % of 29 products have wrong KBZhU', bad; END IF;

  SELECT count(*) INTO bad FROM _hits h JOIN _nutr n ON n.key = h.key
    JOIN menu_items m ON m.id = h.id
   WHERE (NOT n.shawarma AND m.pieces_count IS DISTINCT FROM 8)
      OR (n.shawarma AND m.pieces_count IS NOT NULL);
  IF bad <> 0 THEN RAISE EXCEPTION 'Assertion failed: % products have wrong pieces_count', bad; END IF;

  SELECT count(*) INTO bad FROM menu_items WHERE category = 'sets' AND pieces_count IS NOT NULL;
  IF bad <> 0 THEN RAISE EXCEPTION 'Assertion failed: % sets have pieces_count', bad; END IF;

  SELECT count(*) INTO bad FROM menu_items WHERE pieces_count IS NOT NULL AND pieces_count <> 8;
  IF bad <> 0 THEN RAISE EXCEPTION 'Assertion failed: % rows have pieces_count other than 8', bad; END IF;
END $$;

COMMIT;
-- Next: run nutrition_03_verify.sql (read-only).
