import { cleanup, fireEvent, render, screen, waitFor } from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { ProductForm } from "./ProductForm";

const mocks = vi.hoisted(() => ({
  minimum: 10,
  update: vi.fn(),
  push: vi.fn(),
  refresh: vi.fn(),
}));
vi.mock("next/navigation", () => ({ useRouter: () => ({ push: mocks.push, refresh: mocks.refresh }) }));
vi.mock("jsbarcode", () => ({ default: vi.fn() }));
vi.mock("@/components/DashboardUI", () => ({ ConfirmDialog: () => null }));
vi.mock("@/lib/mongodb/client", () => ({
  createClient: () => ({ from: (table: string) => {
    const query = {
      select: () => query,
      eq: () => query,
      order: async () => ({ data: [], error: null }),
      not: async () => ({ data: [], error: null }),
      update: (payload: unknown) => { mocks.update(payload); return query; },
      single: async () => ({ data: table === "products" ? {
        id: "product-1", name: "Rice", unit: "kg", min_stock_level: mocks.minimum,
      } : null, error: null }),
    };
    return query;
  } }),
}));
afterEach(() => { cleanup(); vi.clearAllMocks(); mocks.minimum = 10; });

it.each([25, 0, 2.5])("saves an existing product's minimum stock as %s and reloads it", async (minimum) => {
  const view = render(<ProductForm productId="product-1" />);
  const field = await screen.findByRole("spinbutton", { name: "Minimum stock" });
  expect(field).toHaveValue(10);
  fireEvent.change(field, { target: { value: String(minimum) } });
  fireEvent.click(screen.getByRole("button", { name: "Save changes" }));
  await waitFor(() => expect(mocks.update).toHaveBeenCalledWith(expect.objectContaining({ min_stock_level: minimum })));
  await waitFor(() => expect(mocks.push).toHaveBeenCalledWith("/products"));
  expect(mocks.refresh).toHaveBeenCalledOnce();
  mocks.minimum = mocks.update.mock.calls[0][0].min_stock_level;
  view.unmount();
  render(<ProductForm productId="product-1" />);
  expect(await screen.findByRole("spinbutton", { name: "Minimum stock" })).toHaveValue(minimum);
});
