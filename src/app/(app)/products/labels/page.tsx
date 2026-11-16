"use client";

import { useEffect, useMemo, useState } from "react";
import JsBarcode from "jsbarcode";
import { PageHeader, useToast } from "@/components/DashboardUI";
import { createClient } from "@/lib/mongodb/client";
import { downloadBarcodePng } from "@/lib/barcode";
import { stockLabelCount } from "@/lib/stock-labels";
import type { StockRow } from "@/lib/types";
import { Download, Printer } from "lucide-react";

interface LabelSelection {
  [productId: string]: number; // copies count
}

export default function LabelsPage() {
  const supabase = createClient();
  const { showToast } = useToast();
  const [products, setProducts] = useState<StockRow[]>([]);
  const [search, setSearch] = useState("");
  const [selection, setSelection] = useState<LabelSelection>({});
  const [showPrice, setShowPrice] = useState(true);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    async function load() {
      const { data, error: loadError } = await supabase
        .from("current_stock")
        .select("*")
        .eq("is_active", true)
        .not("barcode", "is", null)
        .order("name");
      if (loadError) {
        setError(loadError.message);
        setLoading(false);
        return;
      }
      const rows = (data ?? []) as StockRow[];
      setProducts(rows);
      const productId = new URLSearchParams(window.location.search).get("product_id");
      const product = rows.find((row) => row.product_id === productId);
      if (product) setSelection({ [product.product_id]: stockLabelCount(product.stock) });
      setLoading(false);
    }
    load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return products;
    return products.filter(
      (p) =>
        p.name.toLowerCase().includes(q) || (p.barcode ?? "").includes(q)
    );
  }, [products, search]);

  // Print sheet mate flat label list (copies expand karine)
  const labels = useMemo(() => {
    const list: { product: StockRow; key: string }[] = [];
    for (const p of products) {
      const copies = selection[p.product_id] ? stockLabelCount(p.stock) : 0;
      for (let i = 0; i < copies; i++) {
        list.push({ product: p, key: `${p.product_id}-${i}` });
      }
    }
    return list;
  }, [products, selection]);

  // Labels render thaya pachi barcodes draw karo
  useEffect(() => {
    for (const { product, key } of labels) {
      const el = document.getElementById(`bc-${key}`);
      if (el && product.barcode) {
        try {
          JsBarcode(el, product.barcode, {
            format: "CODE128",
            height: 34,
            width: 1.4,
            displayValue: true,
            fontSize: 10,
            margin: 0,
          });
        } catch {
          // invalid code skip
        }
      }
    }
  }, [labels, showPrice]);

  function setCopies(productId: string, copies: number) {
    setSelection((s) => {
      const next = { ...s };
      if (copies <= 0) delete next[productId];
      else next[productId] = stockLabelCount(products.find((product) => product.product_id === productId)?.stock);
      return next;
    });
  }

  const totalLabels = labels.length;
  const selectedProducts = products.filter((p) => (selection[p.product_id] ?? 0) > 0);

  function downloadOne(product: StockRow) {
    if (!product.barcode) return;
    const ok = downloadBarcodePng({
      barcode: product.barcode,
      name: product.name,
      price: showPrice ? Number(product.selling_price) || null : null,
    });
    if (!ok) showToast(`${product.name}: barcode image banavi nathi shakayu`, "error");
  }

  function downloadSelected() {
    if (selectedProducts.length === 0) return;
    // Browsers throttle rapid downloads; stagger them slightly.
    selectedProducts.forEach((product, index) => {
      window.setTimeout(() => downloadOne(product), index * 250);
    });
    showToast(`${selectedProducts.length} barcode PNG download thai rahya che`);
  }

  async function printSelected() {
    const { data, error: stockError } = await supabase.from("current_stock").select("*").eq("is_active", true).not("barcode", "is", null).order("name");
    if (stockError) {
      showToast(stockError.message, "error");
      return;
    }
    const latest = (data ?? []) as StockRow[];
    const changed = selectedProducts.some((product) => {
      const current = latest.find((row) => row.product_id === product.product_id);
      return !current || current.stock !== product.stock || current.barcode !== product.barcode || current.name !== product.name || current.selling_price !== product.selling_price;
    });
    if (changed) {
      setProducts(latest);
      showToast("Stock update thayu che. Labels check karine fari Print karo.", "error");
      return;
    }
    window.print();
  }

  return (
    <div>
      <style>{`
        @media print {
          body * { visibility: hidden; }
          #label-sheet, #label-sheet * { visibility: visible; }
          #label-sheet {
            position: absolute; left: 0; top: 0; width: 100%;
            display: grid !important;
            grid-template-columns: repeat(3, 1fr);
            gap: 4mm; padding: 6mm;
          }
          #label-sheet .label {
            border: 1px dashed #bbb;
            break-inside: avoid;
          }
        }
      `}</style>

      <div className="print:hidden">
        <PageHeader
          title="Print labels"
          description="Select products to print one label per unit in stock."
          actions={
            <>
              <button
                type="button"
                onClick={downloadSelected}
                disabled={selectedProducts.length === 0}
                className="inline-flex items-center gap-1.5 rounded-lg border border-stone-300 bg-white px-3 py-2 text-sm font-medium text-stone-700 hover:bg-stone-50 disabled:opacity-50"
              >
                <Download className="h-4 w-4" aria-hidden="true" />
                Download PNG{selectedProducts.length > 0 ? ` (${selectedProducts.length})` : ""}
              </button>
              <button
                type="button"
                onClick={printSelected}
                disabled={totalLabels === 0}
                className="inline-flex items-center gap-1.5 rounded-lg bg-emerald-700 px-4 py-2 text-sm font-medium text-white hover:bg-emerald-800 disabled:opacity-50"
              >
                <Printer className="h-4 w-4" aria-hidden="true" />
                Print {totalLabels > 0 ? `(${totalLabels})` : ""}
              </button>
            </>
          }
        />
      </div>

      <div className="mt-4 grid gap-4 lg:grid-cols-2 print:hidden">
        {/* PRODUCT SELECTION */}
        <section className="rounded-lg border border-stone-200 bg-white">
          <div className="border-b border-stone-100 p-3">
            <label htmlFor="label-product-search" className="sr-only">
              Search products
            </label>
            <input
              id="label-product-search"
              type="text"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search products..."
              className="w-full rounded-lg border border-stone-300 px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-emerald-600"
            />
            <label className="mt-2 flex items-center gap-2 text-sm text-stone-600">
              <input
                type="checkbox"
                checked={showPrice}
                onChange={(e) => setShowPrice(e.target.checked)}
                className="h-4 w-4 accent-emerald-700"
              />
              Label par price batavo
            </label>
          </div>
          <ul className="max-h-[420px] divide-y divide-stone-100 overflow-y-auto">
            {loading && (
              <li className="px-3 py-6 text-center text-sm text-stone-500">
                Loading products...
              </li>
            )}
            {error && (
              <li role="alert" className="bg-red-50 px-3 py-3 text-sm text-red-800">
                {error}
              </li>
            )}
            {filtered.map((p) => {
              const copies = selection[p.product_id] ? stockLabelCount(p.stock) : 0;
              return (
                <li
                  key={p.product_id}
                  className="flex items-center justify-between px-3 py-2.5"
                >
                  <div className="min-w-0">
                    <p className="truncate text-sm font-medium text-stone-900">
                      {p.name}
                    </p>
                    <p className="truncate font-mono text-xs text-stone-500">
                      {p.barcode} · Stock: {p.stock} {p.unit}
                    </p>
                  </div>
                  <div className="ml-3 flex shrink-0 items-center gap-1">
                    <button
                      type="button"
                      aria-label={`Download barcode PNG for ${p.name}`}
                      title="Download PNG"
                      onClick={() => downloadOne(p)}
                      className="flex h-8 w-8 items-center justify-center rounded-lg border border-stone-300 text-stone-600 hover:bg-stone-50 hover:text-stone-900"
                    >
                      <Download className="h-4 w-4" aria-hidden="true" />
                    </button>
                    <label className="flex items-center gap-2 text-sm text-stone-700">
                      <input
                        type="checkbox"
                        aria-label={`Print stock labels for ${p.name}`}
                        checked={copies > 0}
                        disabled={stockLabelCount(p.stock) === 0}
                        onChange={(e) => setCopies(p.product_id, e.target.checked ? stockLabelCount(p.stock) : 0)}
                        className="h-4 w-4 accent-emerald-700"
                      />
                      {stockLabelCount(p.stock)} labels
                    </label>
                  </div>
                </li>
              );
            })}
            {!loading && !error && filtered.length === 0 && (
              <li className="px-3 py-6 text-center text-sm text-stone-500">
                Barcode vala products nathi. Pehla product ma barcode add karo.
              </li>
            )}
          </ul>
        </section>

        {/* PREVIEW NOTE */}
        <section className="rounded-lg border border-stone-200 bg-white p-5">
          <h2 className="text-sm font-semibold text-stone-900">Preview</h2>
          <p className="mt-1 text-xs text-stone-500">
            Niche je labels dekhay che e j print thashe — A4 sheet par 3
            columns ma. Thermal label printer hoy to browser ni print
            settings ma paper size select karjo.
          </p>
          <p className="mt-2 text-xs text-stone-500">
            Book ke item par stick karva mate: product na naam pase na
            download icon thi PNG download karo, pachi sticker paper par print
            karo.
          </p>
          <p className="mt-2 text-xs text-stone-400">
            Tip: Print dialog ma &quot;Margins: None&quot; ane
            &quot;Scale: 100%&quot; rakhvu best rahese.
          </p>
        </section>
      </div>

      {/* LABEL SHEET (screen preview + print area) */}
      <div
        id="label-sheet"
        className="mt-4 grid grid-cols-2 gap-3 sm:grid-cols-3 md:grid-cols-4"
      >
        {labels.map(({ product, key }) => (
          <div
            key={key}
            className="label flex flex-col items-center rounded-lg border border-stone-200 bg-white px-2 py-2 text-center"
          >
            <p className="w-full truncate text-[11px] font-semibold text-stone-900">
              {product.name}
            </p>
            {showPrice && (
              <p className="text-[11px] font-medium text-stone-700">
                ₹{Number(product.selling_price).toLocaleString("en-IN")}
              </p>
            )}
            <svg id={`bc-${key}`} className="mt-1 max-w-full" />
          </div>
        ))}
        {totalLabels === 0 && (
          <p className="col-span-full rounded-lg border border-dashed border-stone-300 py-10 text-center text-sm text-stone-400 print:hidden">
            Products select karo — labels ahi preview thashe
          </p>
        )}
      </div>
    </div>
  );
}
