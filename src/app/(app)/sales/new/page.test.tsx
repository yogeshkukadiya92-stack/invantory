import { cleanup, fireEvent, render, screen, waitFor } from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import NewSalePage from "./page";

const mocks = vi.hoisted(() => ({ rpc: vi.fn().mockResolvedValue({ data: { sale_id: "sale-1" }, error: null }), push: vi.fn() }));
vi.mock("next/navigation", () => ({ useRouter: () => ({ push: mocks.push }) }));
vi.mock("@/components/BarcodeCameraScanner", () => ({ BarcodeCameraScanner: () => null }));
vi.mock("@/components/DashboardUI", () => ({
  Modal: () => null, PageHeader: () => null, useToast: () => ({ showToast: () => {} }),
}));
vi.mock("@/lib/mongodb/client", () => {
  const client = {
    rpc: mocks.rpc,
    from: (table: string) => {
      const result = { data: table === "locations" ? [{ id: "loc-1", name: "Shop", is_default: true }] : table === "location_stock" ? [{ product_id: "p-1", name: "Rice", unit: "kg", stock: 5, selling_price: 100, gst_rate: 0 }] : [], error: null };
      const query = {
        select: () => query, order: () => query, eq: () => query,
        gt: () => query, in: () => query, or: () => query, limit: () => query,
        then: (resolve: (value: typeof result) => unknown) => Promise.resolve(result).then(resolve),
      };
      return query;
    },
  };
  return { createClient: () => client };
});
afterEach(() => { cleanup(); vi.clearAllMocks(); vi.unstubAllGlobals(); });

it("rejects quantities above available stock in both sale layouts and allows selling exact stock", async () => {
  vi.stubGlobal("localStorage", { getItem: () => null, setItem: vi.fn() });
  render(<NewSalePage />);
  fireEvent.change(screen.getByPlaceholderText("Search product or scan barcode"), { target: { value: "Rice" } });
  fireEvent.click(await screen.findByRole("button", { name: /Rice/ }));
  const fields = screen.getAllByRole("spinbutton", { name: "Quantity for Rice" });
  for (const field of fields) {
    expect(field).toHaveAttribute("max", "5");
    fireEvent.change(field, { target: { value: "6" } });
    expect(field).toHaveValue(1);
    expect(screen.getByText(/quantity stock karta vadhare na hoi shake/)).toBeInTheDocument();
  }
  expect(mocks.rpc).not.toHaveBeenCalled();
  fireEvent.change(fields[0], { target: { value: "5" } });
  for (const field of fields) expect(field).toHaveValue(5);
  fireEvent.click(screen.getByRole("button", { name: /Save sale/ }));
  await waitFor(() => expect(mocks.rpc).toHaveBeenCalledWith("create_sale", expect.objectContaining({
    p_items: [{ product_id: "p-1", quantity: 5, price: 100 }],
  })));
});
