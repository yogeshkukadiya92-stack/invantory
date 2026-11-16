/** One label per whole unit currently in stock; never round up fractional stock. */
export function stockLabelCount(stock: unknown): number {
  const quantity = Number(stock);
  return Number.isFinite(quantity) ? Math.max(0, Math.floor(quantity)) : 0;
}
