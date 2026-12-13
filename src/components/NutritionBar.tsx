'use client'

import { useLocale } from '@/lib/locale-context'
import type { MenuItem } from '@/types'

type NutritionFields = Pick<MenuItem, 'calories' | 'protein' | 'fat' | 'carbs'>

// PostgREST returns numeric columns as numbers, but be tolerant of strings.
function toNum(v: unknown): number | null {
  if (v === null || v === undefined || v === '') return null
  const n = typeof v === 'number' ? v : Number(v)
  return Number.isFinite(n) ? n : null
}

/** True only when the item has a complete KBZhU set to show. */
export function hasNutrition(item: NutritionFields): boolean {
  return (
    toNum(item.calories) !== null &&
    toNum(item.protein) !== null &&
    toNum(item.fat) !== null &&
    toNum(item.carbs) !== null
  )
}

/** Pieces count to display, or null (sets, shawarma rolls, empty values). */
export function getPieces(item: Pick<MenuItem, 'pieces_count'>): number | null {
  const n = toNum(item.pieces_count)
  return n !== null && n > 0 ? Math.round(n) : null
}

export function NutritionBar({ item }: { item: NutritionFields }) {
  const { locale, t } = useLocale()
  if (!hasNutrition(item)) return null

  // Same digits in every language; only the decimal mark follows the locale.
  const mark = locale === 'en' ? '.' : ','
  const dec = (v: unknown) => (toNum(v) as number).toFixed(1).replace('.', mark)
  const kcal = Math.round(toNum(item.calories) as number)

  return (
    <div className="nutrition-wrap">
      <div className="nutrition-bar">
        <span className="nutrition-kcal">
          <svg
            className="nutrition-flame"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            strokeWidth="1.8"
            strokeLinecap="round"
            strokeLinejoin="round"
            aria-hidden="true"
          >
            <path d="M8.5 14.5A2.5 2.5 0 0 0 11 12c0-1.38-.5-2-1-3-1.072-2.143-.224-4.054 2-6 .5 2.5 2 4.9 4 6.5 2 1.6 3 3.5 3 5.5a7 7 0 1 1-14 0c0-1.153.433-2.294 1-3a2.5 2.5 0 0 0 2.5 2.5z" />
          </svg>
          <strong>{kcal}</strong>
          <span className="nutrition-kcal-unit">{t.unit.kcal}</span>
        </span>
        <span className="nutrition-macro">
          <span className="nutrition-label">{t.unit.protein}</span>
          <span className="nutrition-value">{dec(item.protein)} {t.unit.gram}</span>
        </span>
        <span className="nutrition-macro">
          <span className="nutrition-label">{t.unit.fat}</span>
          <span className="nutrition-value">{dec(item.fat)} {t.unit.gram}</span>
        </span>
        <span className="nutrition-macro">
          <span className="nutrition-label">{t.unit.carbs}</span>
          <span className="nutrition-value">{dec(item.carbs)} {t.unit.gram}</span>
        </span>
      </div>
    </div>
  )
}
