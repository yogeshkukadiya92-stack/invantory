import { describe, expect, it, vi } from "vitest";
import {
  indiaDateKey,
  indiaDaysAgoStartIso,
  indiaStartOfDayIso,
  indiaStartOfMonthIso,
} from "./date";

describe("India date helpers", () => {
  it("uses the India calendar date across the UTC midnight boundary", () => {
    const instant = new Date("2026-08-25T20:00:00.000Z");

    expect(indiaDateKey(instant)).toBe("2026-08-26");
    expect(indiaStartOfDayIso(instant)).toBe("2026-08-25T18:30:00.000Z");
  });

  it("returns the first India-local instant of the month", () => {
    expect(indiaStartOfMonthIso(new Date("2026-08-15T12:00:00.000Z"))).toBe(
      "2026-07-31T18:30:00.000Z"
    );
  });

  it("calculates previous India days from the current clock", () => {
    vi.useFakeTimers();
    vi.setSystemTime(new Date("2026-08-26T12:00:00.000Z"));

    expect(indiaDaysAgoStartIso(2)).toBe("2026-08-23T18:30:00.000Z");
    vi.useRealTimers();
  });
});
