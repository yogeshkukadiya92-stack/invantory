import type { Role } from "@/lib/types";

export interface DeleteSaleContext {
  /** Role of the user attempting the delete */
  role: Role | string | null | undefined;
  /** Number of sale_returns already recorded against the sale */
  returnCount: number;
  /** Whether the sale document exists */
  saleExists: boolean;
}

/**
 * Guard for deleting an invoice. Throws a user-facing (Gujarati/English mix,
 * matching the rest of the backend) error when the delete is not allowed.
 *
 * Rules:
 *  - only admins may delete bills
 *  - a bill with returns/credit notes against it cannot be deleted
 */
export function assertCanDeleteSale(context: DeleteSaleContext) {
  if (context.role !== "admin") {
    throw new Error("Bill delete karva mate admin role joie");
  }
  if (!context.saleExists) throw new Error("Sale not found");
  if (context.returnCount > 0) {
    throw new Error("Aa bill par return thayu che, delete nathi thai shaktu");
  }
}

/** Convenience used by the UI to decide whether to show the Delete action. */
export function canDeleteSale(role: Role | string | null | undefined, returnTotal: number) {
  return role === "admin" && returnTotal === 0;
}
