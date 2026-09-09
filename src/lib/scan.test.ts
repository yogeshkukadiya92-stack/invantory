import { describe, expect, it } from "vitest";
import { SCAN_REPEAT_WINDOW_MS, shouldAcceptScan } from "./scan";

describe("shouldAcceptScan", () => {
  const last = { code: "123", at: 10_000 };

  it("rejects empty or whitespace-only codes", () => {
    expect(shouldAcceptScan(last, "", 20_000)).toBe(false);
    expect(shouldAcceptScan(last, "   ", 20_000)).toBe(false);
  });

  it("ignores the same code repeated inside the debounce window", () => {
    expect(shouldAcceptScan(last, "123", 10_000 + SCAN_REPEAT_WINDOW_MS - 1)).toBe(false);
    expect(shouldAcceptScan(last, " 123 ", 10_500)).toBe(false);
  });

  it("accepts the same code again once the window has passed", () => {
    expect(shouldAcceptScan(last, "123", 10_000 + SCAN_REPEAT_WINDOW_MS)).toBe(true);
  });

  it("accepts a different code immediately", () => {
    expect(shouldAcceptScan(last, "456", 10_001)).toBe(true);
  });

  it("honours a custom window", () => {
    expect(shouldAcceptScan(last, "123", 10_100, 50)).toBe(true);
    expect(shouldAcceptScan(last, "123", 10_040, 50)).toBe(false);
  });
});
