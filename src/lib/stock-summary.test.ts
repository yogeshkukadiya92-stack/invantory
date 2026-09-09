import { describe, expect, it } from "vitest";
import { formatUnits, summarizeStockFlow } from "./stock-summary";

// 2026-09-09 15:00 IST → 09:30 UTC
const now = new Date("2026-09-09T09:30:00.000Z");
const todayIst = "2026-09-09T05:00:00.000Z"; // 10:30 IST today
const yesterdayIst = "2026-09-08T10:00:00.000Z"; // yesterday, same month
const lastMonth = "2026-08-20T10:00:00.000Z";

describe("summarizeStockFlow", () => {
  it("splits in and out quantities by today and month", () => {
    const summary = summarizeStockFlow(
      [
        { type: "in", quantity: 50, created_at: todayIst },
        { type: "out", quantity: 5, created_at: todayIst },
        { type: "out", quantity: "7", created_at: yesterdayIst },
        { type: "in", quantity: 20, created_at: yesterdayIst },
      ],
      now
    );
    expect(summary.today).toEqual({ in: 50, out: 5, outEntries: 1 });
    expect(summary.month).toEqual({ in: 70, out: 12, outEntries: 2 });
  });

  it("treats negative adjustments as out and positive adjustments as in", () => {
    const summary = summarizeStockFlow(
      [
        { type: "adjustment", quantity: -3, created_at: todayIst },
        { type: "adjustment", quantity: 4, created_at: todayIst },
      ],
      now
    );
    expect(summary.today).toEqual({ in: 4, out: 3, outEntries: 1 });
  });

  it("ignores movements from before the current month", () => {
    const summary = summarizeStockFlow(
      [{ type: "out", quantity: 99, created_at: lastMonth }],
      now
    );
    expect(summary.month.out).toBe(0);
    expect(summary.today.out).toBe(0);
  });

  it("ignores zero, invalid, and undated quantities", () => {
    const summary = summarizeStockFlow(
      [
        { type: "out", quantity: 0, created_at: todayIst },
        { type: "out", quantity: "abc", created_at: todayIst },
        { type: "out", quantity: 2, created_at: "" },
      ],
      now
    );
    expect(summary.today).toEqual({ in: 0, out: 0, outEntries: 0 });
  });

  it("counts a movement just before IST midnight as yesterday, not today", () => {
    // 2026-09-08 23:59 IST = 2026-09-08T18:29Z
    const summary = summarizeStockFlow(
      [{ type: "out", quantity: 1, created_at: "2026-09-08T18:29:00.000Z" }],
      now
    );
    expect(summary.today.out).toBe(0);
    expect(summary.month.out).toBe(1);
  });
});

describe("formatUnits", () => {
  it("formats with Indian grouping and at most two decimals", () => {
    expect(formatUnits(1234567)).toBe("12,34,567");
    expect(formatUnits(2.456)).toBe("2.46");
  });
});
