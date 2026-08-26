import { describe, expect, it, vi } from "vitest";
import { MongoQueryBuilder } from "./query-builder";

describe("MongoQueryBuilder", () => {
  it("passes filters, ordering, and pagination to the executor", async () => {
    const executor = vi.fn().mockResolvedValue({ data: [], error: null });

    await new MongoQueryBuilder("products", executor)
      .select("id,name", { count: "exact" })
      .eq("active", true)
      .gte("stock", 1)
      .order("name", { ascending: true, nullsFirst: false })
      .range(10, 19);

    expect(executor).toHaveBeenCalledWith({
      action: "select",
      columns: "id,name",
      count: "exact",
      filters: [
        { column: "active", op: "eq", value: true },
        { column: "stock", op: "gte", value: 1 },
      ],
      orFilters: [],
      orders: [{ ascending: true, column: "name", nullsFirst: false }],
      range: { from: 10, to: 19 },
      table: "products",
    });
  });

  it("passes write values and single-result intent to the executor", async () => {
    const executor = vi.fn().mockResolvedValue({ data: null, error: null });

    await new MongoQueryBuilder("products", executor)
      .update({ stock: 4 })
      .eq("id", "product-1")
      .single();

    expect(executor).toHaveBeenCalledWith(
      expect.objectContaining({
        action: "update",
        single: true,
        values: { stock: 4 },
      })
    );
  });
});
