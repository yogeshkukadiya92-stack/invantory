import { cleanup, fireEvent, render, screen, waitFor } from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import LabelsPage from "./page";

const mocks = vi.hoisted(() => ({ stock: 3, toast: vi.fn() }));
vi.mock("jsbarcode", () => ({ default: vi.fn() }));
vi.mock("@/components/DashboardUI", () => ({
  PageHeader: ({ actions }: { actions: React.ReactNode }) => <div>{actions}</div>,
  useToast: () => ({ showToast: mocks.toast }),
}));
vi.mock("@/lib/mongodb/client", () => ({
  createClient: () => ({ from: () => {
    const query = {
      select: () => query, eq: () => query, not: () => query,
      order: async () => ({ data: [
        { product_id: "rice", name: "Rice", barcode: "RICE", stock: mocks.stock, selling_price: 10, unit: "pcs" },
        { product_id: "empty", name: "Empty", barcode: "EMPTY", stock: 0, unit: "pcs" },
      ], error: null }),
    };
    return query;
  } }),
}));
afterEach(() => { cleanup(); mocks.stock = 3; vi.restoreAllMocks(); });

it("selects exactly stock labels and prevents selecting empty stock", async () => {
  const print = vi.spyOn(window, "print").mockImplementation(() => {});
  render(<LabelsPage />);
  fireEvent.click(await screen.findByRole("checkbox", { name: "Print stock labels for Rice" }));
  expect(document.querySelectorAll("#label-sheet .label")).toHaveLength(3);
  expect(screen.getByRole("checkbox", { name: "Print stock labels for Empty" })).toBeDisabled();
  fireEvent.click(screen.getByRole("button", { name: "Print (3)" }));
  await waitFor(() => expect(print).toHaveBeenCalledOnce());
});

it("refreshes labels instead of printing a stale stock count", async () => {
  const print = vi.spyOn(window, "print").mockImplementation(() => {});
  render(<LabelsPage />);
  fireEvent.click(await screen.findByRole("checkbox", { name: "Print stock labels for Rice" }));
  mocks.stock = 1;
  fireEvent.click(screen.getByRole("button", { name: "Print (3)" }));
  await screen.findByRole("button", { name: "Print (1)" });
  expect(print).not.toHaveBeenCalled();
  expect(document.querySelectorAll("#label-sheet .label")).toHaveLength(1);
});
