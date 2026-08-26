"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { type ReactNode, useCallback, useState } from "react";
import type { Profile } from "@/lib/types";
import { Drawer } from "@/components/DashboardUI";
import { SignOutButton } from "@/components/SignOutButton";
import {
  BarChart3,
  Boxes,
  FileChartColumn,
  LayoutDashboard,
  Menu,
  Package,
  Plus,
  ScanLine,
  Settings,
  ShoppingBag,
  ShoppingCart,
  Users,
  Warehouse,
  type LucideIcon,
} from "lucide-react";

interface NavItem {
  href: string;
  icon: LucideIcon;
  label: string;
  shortLabel?: string;
}

const operations: NavItem[] = [
  { href: "/dashboard", icon: LayoutDashboard, label: "Dashboard", shortLabel: "Home" },
  { href: "/sales", icon: ShoppingCart, label: "Sales" },
  { href: "/purchases", icon: ShoppingBag, label: "Purchases" },
  { href: "/products", icon: Package, label: "Products" },
  { href: "/scan", icon: ScanLine, label: "Scan" },
  { href: "/stock", icon: Warehouse, label: "Stock" },
  { href: "/customers", icon: Users, label: "Customers" },
];

const insights: NavItem[] = [
  { href: "/analytics", icon: BarChart3, label: "Analytics" },
  { href: "/reports", icon: FileChartColumn, label: "Reports" },
  { href: "/settings", icon: Settings, label: "Settings" },
];

const mobilePrimary = [operations[0], operations[1], operations[4], operations[3]];

function isActive(pathname: string, href: string) {
  return pathname === href || (href !== "/dashboard" && pathname.startsWith(`${href}/`));
}

function NavLink({ item, pathname, onNavigate }: { item: NavItem; pathname: string; onNavigate?: () => void }) {
  const active = isActive(pathname, item.href);
  const Icon = item.icon;
  return (
    <Link
      href={item.href}
      onClick={onNavigate}
      aria-current={active ? "page" : undefined}
      className={`group relative flex h-11 items-center gap-3 rounded-lg px-3 text-sm font-semibold transition-colors ${
        active
          ? "bg-emerald-50 text-emerald-900"
          : "text-stone-600 hover:bg-stone-100 hover:text-stone-950"
      }`}
    >
      <Icon className={`h-[18px] w-[18px] ${active ? "text-emerald-700" : "text-stone-400 group-hover:text-stone-700"}`} strokeWidth={2} />
      {item.label}
      {active && <span className="absolute inset-y-2 left-0 w-0.5 rounded-full bg-emerald-700" />}
    </Link>
  );
}

export function AppShell({
  children,
  profile,
  userEmail,
}: {
  children: ReactNode;
  profile: Profile | null;
  userEmail: string;
}) {
  const pathname = usePathname();
  const [moreOpen, setMoreOpen] = useState(false);
  const closeMore = useCallback(() => setMoreOpen(false), []);

  return (
    <div className="app-shell min-h-dvh bg-stone-100">
      <aside className="fixed inset-y-0 left-0 z-30 hidden w-64 flex-col border-r border-stone-200 bg-white lg:flex">
        <div className="flex h-[72px] items-center gap-3 border-b border-stone-200 px-5">
          <div className="flex h-10 w-10 items-center justify-center rounded-lg bg-emerald-700 text-white shadow-sm">
            <Boxes className="h-5 w-5" strokeWidth={2.2} />
          </div>
          <div>
            <p className="text-[15px] font-bold text-stone-950">Inventory</p>
            <p className="mt-0.5 text-[11px] font-medium text-stone-500">Operations workspace</p>
          </div>
        </div>

        <nav className="min-h-0 flex-1 overflow-y-auto px-3 py-5" aria-label="Main navigation">
          <p className="px-3 pb-2 text-[11px] font-bold uppercase text-stone-400">Manage</p>
          <div className="space-y-1">
            {operations.map((item) => (
              <NavLink key={item.href} item={item} pathname={pathname} />
            ))}
          </div>
          <p className="mt-7 px-3 pb-2 text-[11px] font-bold uppercase text-stone-400">Insights</p>
          <div className="space-y-1">
            {insights.map((item) => (
              <NavLink key={item.href} item={item} pathname={pathname} />
            ))}
          </div>
        </nav>

        <div className="border-t border-stone-200 p-3">
          <div className="mb-3 flex min-w-0 items-center gap-3 rounded-lg bg-stone-50 p-2.5">
            <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-emerald-100 text-xs font-bold uppercase text-emerald-800">
              {(profile?.full_name || userEmail).slice(0, 2)}
            </div>
            <div className="min-w-0">
              <p className="truncate text-sm font-semibold text-stone-900">
                {profile?.full_name || userEmail}
              </p>
              <p className="mt-0.5 truncate text-xs text-stone-500">
                {profile?.role === "admin" ? "Administrator" : "Staff"}
              </p>
            </div>
          </div>
          <SignOutButton fullWidth />
        </div>
      </aside>

      <div className="lg:pl-64">
        <header className="sticky top-0 z-20 flex h-16 items-center justify-between border-b border-stone-200 bg-white/95 px-4 backdrop-blur lg:hidden">
          <Link href="/dashboard" className="flex items-center gap-2" aria-label="Inventory dashboard">
            <div className="flex h-9 w-9 items-center justify-center rounded-lg bg-emerald-700 text-white shadow-sm">
              <Boxes className="h-[18px] w-[18px]" strokeWidth={2.2} />
            </div>
            <div>
              <span className="block text-sm font-bold text-stone-950">Inventory</span>
              <span className="block text-[10px] font-medium text-stone-500">Operations</span>
            </div>
          </Link>
          <Link
            href="/sales/new"
            className="inline-flex h-10 items-center gap-1.5 rounded-lg bg-emerald-700 px-3 text-sm font-semibold text-white shadow-sm hover:bg-emerald-800"
          >
            <Plus className="h-4 w-4" />
            New sale
          </Link>
        </header>

        <main className="mx-auto max-w-[1440px] px-4 py-5 pb-28 sm:px-6 sm:py-7 lg:px-8 lg:pb-10 xl:px-10">
          {children}
        </main>
      </div>

      <nav className="fixed inset-x-0 bottom-0 z-30 grid h-[72px] grid-cols-5 border-t border-stone-200 bg-white/95 px-2 pb-[env(safe-area-inset-bottom)] shadow-[0_-8px_24px_rgba(15,40,33,0.06)] backdrop-blur lg:hidden" aria-label="Mobile navigation">
        {mobilePrimary.map((item) => {
          const active = isActive(pathname, item.href);
          const Icon = item.icon;
          const scan = item.href === "/scan";
          return (
            <Link
              key={item.href}
              href={item.href}
              aria-current={active ? "page" : undefined}
              className={`relative flex min-w-0 flex-col items-center justify-center gap-1 px-1 text-center text-[11px] font-semibold ${
                active ? "text-emerald-800" : "text-stone-500"
              }`}
            >
              <span className={`flex items-center justify-center ${scan ? "h-10 w-10 rounded-xl bg-emerald-700 text-white shadow-md" : "h-6 w-6"}`}>
                <Icon className={scan ? "h-5 w-5" : "h-[19px] w-[19px]"} strokeWidth={active || scan ? 2.3 : 2} />
              </span>
              {item.shortLabel ?? item.label}
            </Link>
          );
        })}
        <button
          type="button"
          onClick={() => setMoreOpen(true)}
          className={`flex min-w-0 flex-col items-center justify-center gap-1 px-1 text-[11px] font-semibold ${
            [...operations.slice(2, 3), ...operations.slice(5), ...insights].some((item) =>
              isActive(pathname, item.href)
            )
              ? "text-emerald-800"
              : "text-stone-500"
          }`}
          aria-haspopup="dialog"
        >
          <Menu className="h-[19px] w-[19px]" strokeWidth={2} />
          More
        </button>
      </nav>

      <Drawer
        open={moreOpen}
        onClose={closeMore}
        title="Navigation"
        description="Open another inventory workspace"
        size="sm"
      >
        <nav className="space-y-1" aria-label="More navigation">
          {[...operations.slice(2, 3), ...operations.slice(5), ...insights].map((item) => (
            <NavLink
              key={item.href}
              item={item}
              pathname={pathname}
              onNavigate={closeMore}
            />
          ))}
        </nav>
        <div className="mt-6 border-t border-stone-200 pt-5">
          <p className="text-sm font-medium text-stone-900">
            {profile?.full_name || userEmail}
          </p>
          <p className="mt-1 text-xs text-stone-500">
            {profile?.role === "admin" ? "Administrator" : "Staff"}
          </p>
          <div className="mt-4">
            <SignOutButton fullWidth />
          </div>
        </div>
      </Drawer>
    </div>
  );
}
