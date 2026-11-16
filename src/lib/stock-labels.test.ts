import { expect, it } from "vitest";
import { stockLabelCount } from "./stock-labels";

it("prints one label per stocked unit without the old 99-label cap", () => {
  expect(stockLabelCount(10)).toBe(10);
  expect(stockLabelCount(150)).toBe(150);
});
it("never prints beyond stock or for invalid and empty stock", () => {
  for (const stock of [0, -1, null, undefined, NaN, Infinity, "invalid"]) {
    expect(stockLabelCount(stock)).toBe(0);
  }
  expect(stockLabelCount(2.9)).toBe(2);
});
