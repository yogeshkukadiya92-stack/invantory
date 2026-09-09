import { describe, expect, it } from "vitest";
import { collectCompanySuggestions, parseStockFilter, productDisplayName } from "./products";

describe("collectCompanySuggestions", () => {
  it("merges supplier and product company names, de-duplicated and sorted", () => {
    const result = collectCompanySuggestions(
      [{ name: "Navneet" }, { name: "ABC Traders" }],
      [{ company_name: "navneet" }, { company_name: "Classmate" }, { company_name: null }]
    );
    expect(result).toEqual(["ABC Traders", "Classmate", "Navneet"]);
  });

  it("ignores blank and whitespace-only names", () => {
    expect(
      collectCompanySuggestions([{ name: "  " }], [{ company_name: "" }, { company_name: undefined }])
    ).toEqual([]);
  });

  it("trims surrounding whitespace and keeps the first spelling seen", () => {
    expect(
      collectCompanySuggestions([{ name: "  Sundaram " }], [{ company_name: "SUNDARAM" }])
    ).toEqual(["Sundaram"]);
  });
});

describe("productDisplayName", () => {
  it("prefixes the company name when present", () => {
    expect(productDisplayName({ name: "Notebook 100pg", company_name: "Navneet" })).toBe(
      "Navneet · Notebook 100pg"
    );
  });

  it("falls back to the product name when company is missing or blank", () => {
    expect(productDisplayName({ name: "Pen" })).toBe("Pen");
    expect(productDisplayName({ name: "Pen", company_name: null })).toBe("Pen");
    expect(productDisplayName({ name: "Pen", company_name: "   " })).toBe("Pen");
  });
});

describe("parseStockFilter", () => {
  it("accepts the known filter values", () => {
    expect(parseStockFilter("low")).toBe("low");
    expect(parseStockFilter("out")).toBe("out");
  });

  it("falls back to all for anything else", () => {
    expect(parseStockFilter(null)).toBe("all");
    expect(parseStockFilter(undefined)).toBe("all");
    expect(parseStockFilter("")).toBe("all");
    expect(parseStockFilter("LOW")).toBe("all");
    expect(parseStockFilter("everything")).toBe("all");
  });
});
