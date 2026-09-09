/** Same barcode within this window is ignored so one item is not added twice. */
export const SCAN_REPEAT_WINDOW_MS = 2500;

export interface LastScan {
  code: string;
  at: number;
}

/**
 * Camera scanners report the same barcode many times per second. Accept a
 * read only when it is non-empty and either a different code or the same
 * code after the repeat window has passed.
 */
export function shouldAcceptScan(
  last: LastScan,
  code: string,
  now: number,
  windowMs = SCAN_REPEAT_WINDOW_MS
) {
  const clean = code.trim();
  if (!clean) return false;
  return !(last.code === clean && now - last.at < windowMs);
}
