import { describe, expect, it } from "vitest";
import { assertCanDeleteSale, canDeleteSale } from "./sale-rules";

describe("assertCanDeleteSale", () => {
  it("allows an admin to delete a sale without returns", () => {
    expect(() =>
      assertCanDeleteSale({ role: "admin", returnCount: 0, saleExists: true })
    ).not.toThrow();
  });

  it("rejects staff users", () => {
    expect(() =>
      assertCanDeleteSale({ role: "staff", returnCount: 0, saleExists: true })
    ).toThrow(/admin role/);
  });

  it("rejects missing or unknown roles", () => {
    expect(() =>
      assertCanDeleteSale({ role: null, returnCount: 0, saleExists: true })
    ).toThrow(/admin role/);
    expect(() =>
      assertCanDeleteSale({ role: "owner", returnCount: 0, saleExists: true })
    ).toThrow(/admin role/);
  });

  it("rejects when the sale does not exist", () => {
    expect(() =>
      assertCanDeleteSale({ role: "admin", returnCount: 0, saleExists: false })
    ).toThrow("Sale not found");
  });

  it("rejects when returns exist against the sale", () => {
    expect(() =>
      assertCanDeleteSale({ role: "admin", returnCount: 2, saleExists: true })
    ).toThrow(/return thayu/);
  });
});

describe("canDeleteSale", () => {
  it("is true only for admins on sales with no returns", () => {
    expect(canDeleteSale("admin", 0)).toBe(true);
    expect(canDeleteSale("admin", 150)).toBe(false);
    expect(canDeleteSale("staff", 0)).toBe(false);
    expect(canDeleteSale(undefined, 0)).toBe(false);
  });
});
