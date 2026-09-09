import { indiaStartOfDayIso, indiaStartOfMonthIso } from "@/lib/date";

export interface MovementLike {
  type: "in" | "out" | "adjustment" | string;
  quantity: number | string;
  created_at: string;
}

export interface StockFlowTotals {
  /** Units added (type "in" + positive adjustments) */
  in: number;
  /** Units removed (type "out" + negative adjustments), always positive */
  out: number;
  /** Number of movements that removed stock */
  outEntries: number;
}

export interface StockFlowSummary {
  today: StockFlowTotals;
  month: StockFlowTotals;
}

function emptyTotals(): StockFlowTotals {
  return { in: 0, out: 0, outEntries: 0 };
}

function apply(totals: StockFlowTotals, movement: MovementLike) {
  const quantity = Number(movement.quantity);
  if (!Number.isFinite(quantity) || quantity === 0) return;
  if (movement.type === "in") {
    totals.in += Math.abs(quantity);
    return;
  }
  if (movement.type === "out") {
    totals.out += Math.abs(quantity);
    totals.outEntries += 1;
    return;
  }
  // adjustment: sign decides direction
  if (quantity > 0) totals.in += quantity;
  else {
    totals.out += Math.abs(quantity);
    totals.outEntries += 1;
  }
}

/**
 * Summarise stock in/out for today and the current month (India time).
 * `movements` should already be limited to the current month or later; older
 * rows are ignored defensively.
 */
export function summarizeStockFlow(
  movements: MovementLike[],
  now: Date = new Date()
): StockFlowSummary {
  const todayStart = indiaStartOfDayIso(now);
  const monthStart = indiaStartOfMonthIso(now);
  const summary: StockFlowSummary = { today: emptyTotals(), month: emptyTotals() };
  for (const movement of movements) {
    const createdAt = String(movement.created_at ?? "");
    if (!createdAt || createdAt < monthStart) continue;
    apply(summary.month, movement);
    if (createdAt >= todayStart) apply(summary.today, movement);
  }
  return summary;
}

export function formatUnits(value: number) {
  return value.toLocaleString("en-IN", { maximumFractionDigits: 2 });
}
