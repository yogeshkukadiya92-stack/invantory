import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { expect, it, vi } from "vitest";
import NewPurchasePage from "./page";

const { rpc, push } = vi.hoisted(() => ({
  rpc: vi.fn().mockResolvedValue({ data: { po_id: "po-1" }, error: null }),
  push: vi.fn(),
}));
vi.mock("next/navigation", () => ({ useRouter: () => ({ push }) }));
vi.mock("@/lib/mongodb/client", () => ({
  createClient: () => ({
    rpc,
    from: (table: string) => {
      const result = { data: table === "current_stock" ? [{ product_id: "p-1", name: "Rice", unit: "kg", stock: 5, purchase_price: 100 }] : [], error: null };
      const query = {
        select: () => query, order: () => query, eq: () => query,
        or: () => query, limit: () => query,
        then: (resolve: (value: typeof result) => unknown) => Promise.resolve(result).then(resolve),
      };
      return query;
    },
  }),
}));

it("keeps repeated products independently editable and saves each price", async () => {
  render(<NewPurchasePage />);
  fireEvent.click(await screen.findByRole("button", { name: /^Rice Cost:/ }));
  fireEvent.click(screen.getByRole("button", { name: /^Rice Cost:/ }));
  const costs = screen.getAllByRole("spinbutton", { name: "Cost for Rice" });
  fireEvent.change(costs[0], { target: { value: "80" } });
  fireEvent.change(screen.getAllByRole("spinbutton", { name: "Quantity for Rice" })[1], { target: { value: "3" } });
  expect(costs[1]).toHaveValue(100);
  fireEvent.click(screen.getByRole("button", { name: /Save purchase and receive stock/ }));
  await waitFor(() => expect(rpc).toHaveBeenCalledWith("create_purchase_order", expect.objectContaining({
    p_items: [
      { product_id: "p-1", quantity: 1, cost: 80 },
      { product_id: "p-1", quantity: 3, cost: 100 },
    ],
  })));
  fireEvent.click(screen.getAllByRole("button", { name: "Remove Rice" })[0]);
  expect(screen.getAllByRole("spinbutton", { name: "Cost for Rice" })).toHaveLength(1);
  expect(screen.getByRole("spinbutton", { name: "Cost for Rice" })).toHaveValue(100);
});
