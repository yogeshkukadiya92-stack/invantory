import { createClient } from "@/lib/mongodb/server";
import { DashboardProductSearch } from "@/components/DashboardProductSearch";
import { ShareLowStockButton } from "@/components/ShareLowStockButton";
import type { BatchStockRow, StockRow } from "@/lib/types";
import Link from "next/link";
import { indiaStartOfDayIso, indiaStartOfMonthIso } from "@/lib/date";
import { formatUnits, summarizeStockFlow, type MovementLike } from "@/lib/stock-summary";
import { PageHeader } from "@/components/DashboardUI";
import {
  AlertTriangle,
  Activity,
  ArrowDownToLine,
  ArrowUpFromLine,
  ArrowUpRight,
  Boxes,
  CheckCircle2,
  ChevronRight,
  Clock3,
  IndianRupee,
  Package,
  ShoppingCart,
  type LucideIcon,
} from "lucide-react";

export const dynamic = "force-dynamic";

export default async function DashboardPage() {
  const supabase = await createClient();

  const today = indiaStartOfDayIso();
  const monthStart = indiaStartOfMonthIso();
  const [
    stockResult,
    lowStockResult,
    movementResult,
    salesResult,
    returnsResult,
    expiringResult,
    flowResult,
  ] = await Promise.all([
    supabase.from("current_stock").select("*").eq("is_active", true),
    supabase.from("low_stock").select("*", { count: "exact" }).limit(10),
    supabase
      .from("stock_movements")
      .select("id, type, quantity, created_at, products(name)")
      .order("created_at", { ascending: false })
      .limit(8),
    supabase.from("sales").select("grand_total").gte("created_at", today),
    supabase.from("sale_returns").select("total").gte("created_at", today),
    supabase
      .from("expiring_stock")
      .select("*")
      .order("expiry_date")
      .limit(10),
    supabase
      .from("stock_movements")
      .select("type, quantity, created_at")
      .gte("created_at", monthStart),
  ]);
  const stockRows = stockResult.data;
  const lowStock = lowStockResult.data;
  const recentMovements = movementResult.data;
  const todaySales = salesResult.data;
  const todayReturns = returnsResult.data;
  const expiring = expiringResult.data;
  const loadError =
    stockResult.error ??
    lowStockResult.error ??
    movementResult.error ??
    salesResult.error ??
    returnsResult.error ??
    expiringResult.error ??
    flowResult.error;
  const expiringRows = (expiring ?? []) as BatchStockRow[];
  const flow = summarizeStockFlow((flowResult.data ?? []) as MovementLike[]);

  const rows = (stockRows ?? []) as StockRow[];
  const totalProducts = rows.length;
  const totalUnits = rows.reduce((sum, row) => sum + Number(row.stock), 0);
  const totalValue = rows.reduce((sum, r) => sum + Number(r.stock_value), 0);
  const lowCount = lowStockResult.count ?? lowStock?.length ?? 0;
  const outOfStockCount = rows.filter((row) => Number(row.stock) <= 0).length;
  const lowOnlyCount = rows.filter(
    (row) => Number(row.stock) > 0 && Number(row.stock) <= Number(row.min_stock_level)
  ).length;
  const healthyCount = Math.max(0, totalProducts - lowOnlyCount - outOfStockCount);
  const healthPercent = totalProducts > 0 ? Math.round((healthyCount / totalProducts) * 100) : 100;
  const todayTotal =
    ((todaySales ?? []) as { grand_total: number }[]).reduce(
      (sum, sale) => sum + Number(sale.grand_total),
      0
    ) -
    ((todayReturns ?? []) as { total: number }[]).reduce(
      (sum, saleReturn) => sum + Number(saleReturn.total),
      0
    );
  const recentMovementRows = (recentMovements ?? []) as {
    created_at: string;
    id: string;
    products: { name: string } | null;
    quantity: number;
    type: "in" | "out" | "adjustment";
  }[];

  const stats: Array<{
    alert?: boolean;
    helper: string;
    href?: string;
    hrefLabel?: string;
    icon: LucideIcon;
    label: string;
    tone: string;
    value: string;
  }> = [
    {
      label: "Today's sales",
      value:
        "₹" + todayTotal.toLocaleString("en-IN", { maximumFractionDigits: 0 }),
      helper: "Net of today's returns",
      icon: ShoppingCart,
      tone: "bg-emerald-50 text-emerald-700",
    },
    {
      label: "Products",
      value: totalProducts.toLocaleString("en-IN"),
      helper: `${totalUnits.toLocaleString("en-IN")} total units`,
      icon: Package,
      tone: "bg-sky-50 text-sky-700",
    },
    {
      label: "Stock value",
      value: "₹" + totalValue.toLocaleString("en-IN", { maximumFractionDigits: 0 }),
      helper: "At recorded purchase cost",
      icon: IndianRupee,
      tone: "bg-violet-50 text-violet-700",
    },
    {
      label: "Low stock items",
      value: String(lowCount),
      helper: lowCount > 0 ? "Tap to see the list" : "All levels healthy",
      alert: lowCount > 0,
      href: "/products?stock=low",
      hrefLabel: "View low stock products",
      icon: AlertTriangle,
      tone: lowCount > 0 ? "bg-red-50 text-red-700" : "bg-emerald-50 text-emerald-700",
    },
    {
      label: "Stock in today",
      value: formatUnits(flow.today.in),
      helper: `This month: ${formatUnits(flow.month.in)} units`,
      href: "/stock",
      hrefLabel: "Open stock history",
      icon: ArrowDownToLine,
      tone: "bg-sky-50 text-sky-700",
    },
    {
      label: "Stock out today",
      value: formatUnits(flow.today.out),
      helper: `This month: ${formatUnits(flow.month.out)} units`,
      href: "/stock",
      hrefLabel: "Open stock history",
      icon: ArrowUpFromLine,
      tone: flow.today.out > 0 ? "bg-amber-50 text-amber-700" : "bg-stone-100 text-stone-600",
    },
  ];

  return (
    <div>
      <PageHeader
        eyebrow="Business overview"
        title="Dashboard"
        description="Today's sales, stock health, and recent inventory movement"
        actions={
          <>
            <Link href="/purchases/new" className="inline-flex h-10 items-center gap-2 rounded-lg border border-stone-300 bg-white px-3.5 text-sm font-semibold text-stone-700 shadow-sm hover:bg-stone-50">
              <ArrowDownToLine className="h-4 w-4" />
              New purchase
            </Link>
            <Link href="/sales/new" className="inline-flex h-10 items-center gap-2 rounded-lg bg-emerald-700 px-3.5 text-sm font-semibold text-white shadow-sm hover:bg-emerald-800">
              <ArrowUpRight className="h-4 w-4" />
              New sale
            </Link>
          </>
        }
      />

      {loadError && (
        <p role="alert" className="mt-4 rounded-md border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-800">
          Dashboard data load nathi thayu: {loadError.message}
        </p>
      )}

      <div className="mt-5 grid grid-cols-2 gap-3 md:grid-cols-3 xl:grid-cols-6">
        {stats.map((s) => {
          const card = (
            <>
              <div className="flex items-start justify-between gap-3">
                <div className="min-w-0">
                  <p className="text-xs font-semibold text-stone-500">{s.label}</p>
                  <p
                    className={`mt-1.5 truncate text-2xl font-bold ${
                      s.alert ? "text-red-700" : "text-stone-950"
                    }`}
                  >
                    {s.value}
                  </p>
                </div>
                <span className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-lg ${s.tone}`}>
                  <s.icon className="h-[18px] w-[18px]" strokeWidth={2.2} />
                </span>
              </div>
              <p className="mt-2 flex min-h-8 items-center gap-1 text-[11px] font-medium leading-4 text-stone-400 sm:min-h-0">
                {s.helper}
                {s.href && <ChevronRight className="h-3 w-3" aria-hidden="true" />}
              </p>
            </>
          );
          const className = `block rounded-lg border bg-white p-4 shadow-[var(--app-shadow)] ${
            s.alert ? "border-red-300" : "border-stone-200"
          }`;
          return s.href ? (
            <Link
              key={s.label}
              href={s.href}
              aria-label={s.hrefLabel ?? s.label}
              className={`${className} transition-colors hover:border-emerald-300 hover:bg-emerald-50/40 focus:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600`}
            >
              {card}
            </Link>
          ) : (
            <div key={s.label} className={className}>
              {card}
            </div>
          );
        })}
      </div>

      <section className="mt-4 grid overflow-hidden rounded-lg border border-stone-200 bg-white lg:grid-cols-[minmax(0,0.8fr)_minmax(0,1.2fr)]">
        <div className="flex items-center gap-5 border-b border-stone-200 p-5 lg:border-b-0 lg:border-r">
          <div className="relative h-28 w-28 shrink-0">
            <svg className="h-28 w-28 -rotate-90" viewBox="0 0 120 120" role="img" aria-label={`${healthPercent}% products have healthy stock`}>
              <circle cx="60" cy="60" r="48" fill="none" stroke="#e7eeeb" strokeWidth="12" />
              <circle
                cx="60"
                cy="60"
                r="48"
                fill="none"
                stroke="#006047"
                strokeWidth="12"
                strokeLinecap="round"
                strokeDasharray={`${Math.PI * 96}`}
                strokeDashoffset={`${Math.PI * 96 * (1 - healthPercent / 100)}`}
              />
            </svg>
            <div className="absolute inset-0 flex flex-col items-center justify-center">
              <span className="text-2xl font-bold text-stone-950">{healthPercent}%</span>
              <span className="text-[10px] font-semibold text-stone-500">healthy</span>
            </div>
          </div>
          <div className="min-w-0">
            <div className="flex items-center gap-2">
              <Boxes className="h-[18px] w-[18px] text-emerald-700" />
              <h2 className="text-sm font-bold text-stone-900">Inventory health</h2>
            </div>
            <p className="mt-2 text-sm leading-5 text-stone-500">
              {healthyCount} of {totalProducts} active products are above their minimum stock level.
            </p>
            <Link href="/stock" className="mt-3 inline-flex items-center gap-1.5 text-sm font-semibold text-emerald-700 hover:text-emerald-800">
              Open stock workspace
              <ArrowUpRight className="h-3.5 w-3.5" />
            </Link>
          </div>
        </div>
        <div className="grid grid-cols-3 divide-x divide-stone-200">
          <div className="flex min-w-0 flex-col justify-center p-4 sm:p-5">
            <span className="h-2 w-2 rounded-full bg-emerald-600" />
            <p className="mt-3 text-2xl font-bold text-stone-950">{healthyCount}</p>
            <p className="mt-1 text-xs font-semibold text-stone-500">Healthy</p>
          </div>
          <div className="flex min-w-0 flex-col justify-center p-4 sm:p-5">
            <span className="h-2 w-2 rounded-full bg-amber-500" />
            <p className="mt-3 text-2xl font-bold text-stone-950">{lowOnlyCount}</p>
            <p className="mt-1 text-xs font-semibold text-stone-500">Running low</p>
          </div>
          <div className="flex min-w-0 flex-col justify-center p-4 sm:p-5">
            <span className="h-2 w-2 rounded-full bg-red-600" />
            <p className="mt-3 text-2xl font-bold text-stone-950">{outOfStockCount}</p>
            <p className="mt-1 text-xs font-semibold text-stone-500">Out of stock</p>
          </div>
        </div>
      </section>

      <DashboardProductSearch products={rows} />

      <div className="mt-6 grid gap-4 lg:grid-cols-2">
        {/* Low stock list */}
        <section className="overflow-hidden rounded-lg border border-stone-200 bg-white">
          <div className="flex items-center justify-between border-b border-stone-100 px-4 py-3">
            <Link
              href="/products?stock=low"
              className="flex items-center gap-2 text-sm font-bold text-stone-900 hover:text-emerald-800"
            >
              <AlertTriangle className="h-4 w-4 text-amber-600" />
              Low stock alerts
              {lowCount > 0 && (
                <span className="rounded-full bg-red-50 px-2 py-0.5 text-[11px] font-semibold text-red-700">
                  {lowCount}
                </span>
              )}
            </Link>
            <ShareLowStockButton
              items={((lowStock ?? []) as StockRow[]).map((i) => ({
                name: i.name,
                stock: i.stock,
                unit: i.unit,
                min_stock_level: i.min_stock_level,
              }))}
            />
          </div>
          {lowCount === 0 ? (
            <div className="flex items-center gap-3 px-4 py-6 text-sm text-stone-500">
              <span className="flex h-9 w-9 items-center justify-center rounded-lg bg-emerald-50 text-emerald-700">
                <CheckCircle2 className="h-[18px] w-[18px]" />
              </span>
              All good — nothing below minimum level.
            </div>
          ) : (
            <ul className="divide-y divide-stone-100">
              {(lowStock as StockRow[]).map((item) => (
                <li key={item.product_id}>
                  <Link
                    href={`/products/${item.product_id}`}
                    className="flex items-center justify-between gap-3 px-4 py-3 hover:bg-stone-50"
                  >
                    <div className="min-w-0">
                      <p className="truncate text-sm font-medium text-stone-900">
                        {item.name}
                      </p>
                      <p className="text-xs text-stone-500">
                        Min level: {item.min_stock_level} {item.unit}
                      </p>
                    </div>
                    <span className="shrink-0 rounded-full bg-red-50 px-2.5 py-1 text-xs font-semibold text-red-700">
                      {item.stock} left
                    </span>
                  </Link>
                </li>
              ))}
              {lowCount > (lowStock?.length ?? 0) && (
                <li>
                  <Link
                    href="/products?stock=low"
                    className="flex items-center justify-center gap-1 px-4 py-3 text-sm font-semibold text-emerald-700 hover:bg-emerald-50"
                  >
                    View all {lowCount} low stock products
                    <ChevronRight className="h-4 w-4" aria-hidden="true" />
                  </Link>
                </li>
              )}
            </ul>
          )}
        </section>

        {/* Expiring soon */}
        {expiringRows.length > 0 && (
          <section className="overflow-hidden rounded-lg border border-amber-300 bg-white">
            <div className="border-b border-stone-100 px-4 py-3">
              <h2 className="flex items-center gap-2 text-sm font-bold text-stone-900">
                <Clock3 className="h-4 w-4 text-amber-600" />
                Expiring soon (60 days)
              </h2>
            </div>
            <ul className="divide-y divide-stone-100">
              {expiringRows.map((item) => {
                const expired =
                  item.expiry_date !== null &&
                  new Date(item.expiry_date) < new Date();
                return (
                  <li
                    key={`${item.batch_id}-${item.location_id}`}
                    className="flex items-center justify-between px-4 py-3"
                  >
                    <div>
                      <p className="text-sm font-medium text-stone-900">
                        {item.product_name}
                      </p>
                      <p className="text-xs text-stone-500">
                        Batch {item.batch_no} · {item.location_name} ·{" "}
                        {item.stock} {item.unit}
                      </p>
                    </div>
                    <span
                      className={`rounded-full px-2.5 py-1 text-xs font-semibold ${
                        expired
                          ? "bg-red-50 text-red-700"
                          : "bg-amber-50 text-amber-700"
                      }`}
                    >
                      {expired ? "EXPIRED · " : ""}
                      {item.expiry_date
                        ? new Date(item.expiry_date).toLocaleDateString(
                            "en-IN",
                            { day: "numeric", month: "short", year: "2-digit" }
                          )
                        : ""}
                    </span>
                  </li>
                );
              })}
            </ul>
          </section>
        )}

        {/* Recent movements */}
        <section className="overflow-hidden rounded-lg border border-stone-200 bg-white">
          <div className="border-b border-stone-100 px-4 py-3">
            <h2 className="flex items-center gap-2 text-sm font-bold text-stone-900">
              <Activity className="h-4 w-4 text-emerald-700" />
              Recent activity
            </h2>
          </div>
          {recentMovementRows.length === 0 ? (
            <p className="px-4 py-6 text-sm text-stone-500">
              No stock entries yet. Add a product and record your first
              stock-in.
            </p>
          ) : (
            <ul className="divide-y divide-stone-100">
              {recentMovementRows.map((m) => {
                const productName =
                  (m.products as unknown as { name: string } | null)?.name ??
                  "Unknown product";
                const badge =
                  m.type === "in"
                    ? "bg-emerald-50 text-emerald-700"
                    : m.type === "out"
                      ? "bg-amber-50 text-amber-700"
                      : "bg-stone-100 text-stone-600";
                const label =
                  m.type === "in" ? "In" : m.type === "out" ? "Out" : "Adjust";
                return (
                  <li
                    key={m.id}
                    className="flex items-center justify-between px-4 py-3"
                  >
                    <div>
                      <p className="text-sm font-medium text-stone-900">
                        {productName}
                      </p>
                      <p className="text-xs text-stone-500">
                        {new Date(m.created_at).toLocaleString("en-IN", {
                          dateStyle: "medium",
                          timeStyle: "short",
                        })}
                      </p>
                    </div>
                    <span
                      className={`rounded-full px-2.5 py-1 text-xs font-semibold ${badge}`}
                    >
                      {label}{" "}
                      {Math.abs(m.quantity)}
                    </span>
                  </li>
                );
              })}
            </ul>
          )}
        </section>
      </div>
    </div>
  );
}
