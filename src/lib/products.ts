/**
 * Company / buyer name suggestions for the product form.
 * Merges supplier names with company names already used on products,
 * de-duplicated case-insensitively and sorted alphabetically.
 */
export function collectCompanySuggestions(
  suppliers: { name: string }[],
  products: { company_name: string | null | undefined }[]
): string[] {
  const seen = new Map<string, string>();
  const add = (value: string | null | undefined) => {
    const text = String(value ?? "").trim();
    if (!text) return;
    const key = text.toLowerCase();
    if (!seen.has(key)) seen.set(key, text);
  };
  for (const supplier of suppliers) add(supplier.name);
  for (const product of products) add(product.company_name);
  return [...seen.values()].sort((a, b) => a.localeCompare(b));
}

/**
 * Display label for a product: "Company · Product" when a company is set,
 * otherwise just the product name.
 */
export function productDisplayName(product: {
  name: string;
  company_name?: string | null;
}): string {
  const company = String(product.company_name ?? "").trim();
  return company ? `${company} · ${product.name}` : product.name;
}

export type StockFilter = "all" | "low" | "out";

/** Parse the `?stock=` query parameter used by dashboard → products links. */
export function parseStockFilter(value: string | null | undefined): StockFilter {
  return value === "low" || value === "out" ? value : "all";
}
