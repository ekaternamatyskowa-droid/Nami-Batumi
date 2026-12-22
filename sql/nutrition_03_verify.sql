-- ============================================================
-- NAMI — KBZhU + pieces: READ-ONLY verification. Changes nothing.
-- Run after nutrition_02_fill_data.sql. In the Supabase SQL Editor only the
-- LAST statement's result is shown, so select and run each block separately.
-- ============================================================

-- ── BLOCK 1: summary — every row should say PASS (INFO rows are for reading) ──
WITH exp(key, shawarma, kcal, p, f, c) AS (VALUES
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
    ('Shaurma-roll shrimp', TRUE, 924, 41.6, 46.5, 86)
),
hits AS (
  SELECT e.key, e.shawarma, e.kcal, e.p, e.f, e.c, m.*
    FROM exp e
    JOIN menu_items m
      ON ( NOT e.shawarma
           AND ( lower(trim(m.name_en)) = lower(e.key) OR lower(trim(m.name_ru)) = lower(e.key) ) )
      OR ( e.shawarma
           AND m.category = 'tempura'
           AND concat_ws('|', m.name_ru, m.name_en, m.name_ka) = concat_ws('|', e.key, e.key, e.key) )
),
checks(ord, label, expected, actual) AS (
  SELECT 1, '29 products each matched by exactly one row', 29,
         (SELECT count(*) FROM exp e WHERE (SELECT count(*) FROM hits h WHERE h.key = e.key) = 1)
  UNION ALL SELECT 2, '29 products have the exact agreed KBZhU values', 29,
         (SELECT count(*) FROM hits WHERE calories = kcal AND protein = p AND fat = f AND carbs = c)
  UNION ALL SELECT 3, 'rows with a complete KBZhU in the whole table (no stray data)', 29,
         (SELECT count(*) FROM menu_items WHERE calories IS NOT NULL AND protein IS NOT NULL
                                           AND fat IS NOT NULL AND carbs IS NOT NULL)
  UNION ALL SELECT 4, 'non-shawarma products with pieces_count = 8', 27,
         (SELECT count(*) FROM hits WHERE NOT shawarma AND pieces_count = 8)
  UNION ALL SELECT 5, 'shawarma rolls (Shaurma-roll salmon / shrimp, exact names) with pieces_count NULL', 2,
         (SELECT count(*) FROM hits WHERE shawarma AND pieces_count IS NULL)
  UNION ALL SELECT 6, 'sets with pieces_count NOT NULL (must be 0)', 0,
         (SELECT count(*) FROM menu_items WHERE category = 'sets' AND pieces_count IS NOT NULL)
  UNION ALL SELECT 7, 'rows with pieces_count other than 8 / NULL (must be 0)', 0,
         (SELECT count(*) FROM menu_items WHERE pieces_count IS NOT NULL AND pieces_count <> 8)
  UNION ALL SELECT 8, 'the 29 sit in menu-visible roll categories (cold_rolls/baked_rolls/tempura)', 29,
         (SELECT count(*) FROM hits WHERE category IN ('cold_rolls','baked_rolls','tempura'))
  UNION ALL SELECT 9, 'of the 29: in cold_rolls (agreed split 19)', 19,
         (SELECT count(*) FROM hits WHERE category = 'cold_rolls')
  UNION ALL SELECT 10, 'of the 29: in baked_rolls (agreed split 7)', 7,
         (SELECT count(*) FROM hits WHERE category = 'baked_rolls')
  UNION ALL SELECT 11, 'of the 29: in tempura (agreed split 3)', 3,
         (SELECT count(*) FROM hits WHERE category = 'tempura')
)
SELECT ord, label, expected, actual,
       CASE WHEN expected = actual THEN 'PASS' ELSE 'FAIL' END AS result
  FROM checks
UNION ALL
SELECT 90, 'INFO: roll-category rows WITHOUT KBZhU (no blue bar on the site) — see block 3',
       NULL, (SELECT count(*) FROM menu_items
               WHERE category IN ('cold_rolls','baked_rolls','tempura')
                 AND (calories IS NULL OR protein IS NULL OR fat IS NULL OR carbs IS NULL)), 'INFO'
ORDER BY ord;
-- Rows 9–11: if only the split differs (the total in row 8 is 29) it is just the category
-- naming in the DB (e.g. Ruby in baked_rolls) — not an error. Fix nothing unless row 1–7 FAIL.

-- ── BLOCK 2: the 29 products as stored (compare with the agreed table) ────────
SELECT m.category, m.name_en, m.name_ru, m.calories, m.protein, m.fat, m.carbs, m.pieces_count, m.id
  FROM menu_items m
 WHERE m.calories IS NOT NULL
 ORDER BY m.category, m.sort_order;

-- ── BLOCK 3: products WITHOUT KBZhU, shown separately (expected: Caviar, Ignite) ─
SELECT category, name_en, name_ru, pieces_count, id
  FROM menu_items
 WHERE category IN ('cold_rolls','baked_rolls','tempura')
   AND (calories IS NULL OR protein IS NULL OR fat IS NULL OR carbs IS NULL)
 ORDER BY category, sort_order;

-- ── BLOCK 4: pieces_count by category (sets and shawarma must show 0 with pieces) ─
SELECT category,
       count(*)                                        AS products,
       count(*) FILTER (WHERE pieces_count = 8)        AS with_8_pieces,
       count(*) FILTER (WHERE pieces_count IS NULL)    AS pieces_null,
       count(*) FILTER (WHERE calories IS NOT NULL)    AS with_kbzhu
  FROM menu_items
 GROUP BY category
 ORDER BY category;

-- ── BLOCK 5: shawarma rolls and sets must have pieces_count NULL ──────────────
SELECT category, name_ru, name_en, pieces_count,
       CASE WHEN pieces_count IS NULL THEN 'OK' ELSE 'WRONG' END AS status
  FROM menu_items
 WHERE category = 'sets' OR concat_ws(' ', name_ru, name_en, name_ka) ~* '(шаурм|Шаурм|shawarma|shaurma|Shaurma|შაურმ)'
 ORDER BY category, sort_order;

-- ── BLOCK 6: products in categories the menu does NOT show (legacy values) ────
-- Anything listed here with KBZhU would not appear on the site.
SELECT category, name_en, name_ru, calories, pieces_count, id
  FROM menu_items
 WHERE category NOT IN ('cold_rolls','baked_rolls','tempura','sets','sauces')
 ORDER BY category, sort_order;
