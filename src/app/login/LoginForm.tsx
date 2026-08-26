"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { createClient } from "@/lib/mongodb/client";
import {
  ArrowRight,
  BarChart3,
  Boxes,
  Eye,
  EyeOff,
  LockKeyhole,
  Mail,
  ScanLine,
  Warehouse,
} from "lucide-react";

export function LoginForm({
  isBackendConfigured,
}: {
  isBackendConfigured: boolean;
}) {
  const router = useRouter();

  const [mode, setMode] = useState<"signin" | "signup">("signin");
  const [fullName, setFullName] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  async function handleSubmit() {
    if (loading) return;
    setLoading(true);
    setError(null);
    setNotice(null);

    let supabase: ReturnType<typeof createClient>;
    try {
      supabase = createClient();
    } catch {
      setError(
        "MongoDB is not configured. Add the required environment variables before signing in."
      );
      setLoading(false);
      return;
    }

    if (mode === "signin") {
      const { error } = await supabase.auth.signInWithPassword({
        email,
        password,
      });
      if (error) {
        setError(error.message);
        setLoading(false);
        return;
      }
      router.push("/dashboard");
      router.refresh();
    } else {
      const { data, error } = await supabase.auth.signUp({
        email,
        password,
        options: { data: { full_name: fullName } },
      });
      if (error) {
      const friendly =
        error.message.includes("Database error saving new user") ||
        error.message.includes("signup_not_invited")
            ? "Aa email invited nathi. Admin ne Settings -> Invited emails ma add karva kaho."
            : error.message;
        setError(friendly);
        setLoading(false);
        return;
      }
      if (!data.session) {
        setNotice("Account created. Check your email to confirm, then sign in.");
        setMode("signin");
        setLoading(false);
        return;
      }
      router.push("/dashboard");
      router.refresh();
    }
  }

  return (
    <main className="grid min-h-dvh bg-stone-100 lg:grid-cols-[minmax(320px,0.85fr)_minmax(520px,1.15fr)]">
      <section className="relative hidden overflow-hidden bg-emerald-950 p-10 text-white lg:flex lg:flex-col lg:justify-between xl:p-14">
        <div className="flex items-center gap-3">
          <span className="flex h-11 w-11 items-center justify-center rounded-lg bg-white text-emerald-800 shadow-lg">
            <Boxes className="h-5 w-5" strokeWidth={2.2} />
          </span>
          <div>
            <p className="text-lg font-bold">Inventory</p>
            <p className="text-xs font-medium text-emerald-200">Operations workspace</p>
          </div>
        </div>

        <div className="max-w-lg">
          <div className="grid grid-cols-3 gap-3">
            {[
              { icon: Warehouse, label: "Stock" },
              { icon: ScanLine, label: "Scan" },
              { icon: BarChart3, label: "Insights" },
            ].map((item) => (
              <div key={item.label} className="rounded-lg border border-white/15 bg-white/10 p-4 backdrop-blur-sm">
                <item.icon className="h-5 w-5 text-emerald-200" />
                <p className="mt-5 text-sm font-semibold">{item.label}</p>
              </div>
            ))}
          </div>
          <h1 className="mt-8 max-w-md text-4xl font-bold leading-tight">
            Welcome to your operations workspace.
          </h1>
        </div>

        <p className="text-xs font-medium text-emerald-200/70">Secure inventory access</p>
      </section>

      <section className="flex items-center justify-center px-4 py-10 sm:px-8 lg:px-12">
        <div className="w-full max-w-md">
          <div className="mb-7 lg:hidden">
            <div className="flex items-center gap-3">
              <span className="flex h-11 w-11 items-center justify-center rounded-lg bg-emerald-700 text-white shadow-sm">
                <Boxes className="h-5 w-5" strokeWidth={2.2} />
              </span>
              <div>
                <p className="text-lg font-bold text-stone-950">Inventory</p>
                <p className="text-xs font-medium text-stone-500">Operations workspace</p>
              </div>
            </div>
          </div>

          <div className="mb-6">
            <p className="text-xs font-bold uppercase text-emerald-700">Secure access</p>
            <h2 className="mt-2 text-3xl font-bold text-stone-950">
              {mode === "signin" ? "Welcome back" : "Create your account"}
            </h2>
            <p className="mt-2 text-sm text-stone-500">
            {mode === "signin"
              ? "Sign in to manage your stock"
              : "Create your account (invited emails only)"}
            </p>
          </div>

        <form
          className="rounded-lg border border-stone-200 bg-white p-6 shadow-[var(--app-shadow)] sm:p-7"
          onSubmit={(event) => {
            event.preventDefault();
            void handleSubmit();
          }}
        >
          {!isBackendConfigured && (
            <div className="mb-4 rounded-lg border border-amber-200 bg-amber-50 px-3 py-2 text-sm text-amber-900">
              MongoDB is not configured on this deployment. Add MONGODB_URI
              and a SESSION_SECRET of at least 32 characters, then redeploy.
            </div>
          )}

          {mode === "signup" && (
            <div className="mb-4">
              <label
                htmlFor="full-name"
                className="block text-sm font-medium text-stone-700 mb-1"
              >
                Full name
              </label>
              <div className="relative">
              <input
                id="full-name"
                type="text"
                required={mode === "signup"}
                value={fullName}
                onChange={(e) => setFullName(e.target.value)}
                className="w-full rounded-lg border border-stone-300 px-3 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-emerald-600"
                placeholder="Business owner name"
                autoComplete="name"
              />
              </div>
            </div>
          )}

          <div className="mb-4">
            <label
              htmlFor="email"
              className="block text-sm font-medium text-stone-700 mb-1"
            >
              Email
            </label>
            <div className="relative">
            <Mail className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-stone-400" />
            <input
              id="email"
              type="email"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="w-full rounded-lg border border-stone-300 py-2.5 pl-9 pr-3 text-sm focus:outline-none focus:ring-2 focus:ring-emerald-600"
              placeholder="you@example.com"
              autoComplete="email"
            />
            </div>
          </div>

          <div className="mb-4">
            <label
              htmlFor="password"
              className="block text-sm font-medium text-stone-700 mb-1"
            >
              Password
            </label>
            <div className="relative">
              <LockKeyhole className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-stone-400" />
              <input
                id="password"
                type={showPassword ? "text" : "password"}
                required
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                className="w-full rounded-lg border border-stone-300 py-2.5 pl-9 pr-11 text-sm focus:outline-none focus:ring-2 focus:ring-emerald-600"
                placeholder="••••••••"
                autoComplete={mode === "signin" ? "current-password" : "new-password"}
              />
              <button
                type="button"
                onClick={() => setShowPassword((value) => !value)}
                className="absolute inset-y-0 right-0 flex w-11 items-center justify-center text-stone-500 hover:text-stone-800"
                aria-label={showPassword ? "Hide password" : "Show password"}
                title={showPassword ? "Hide password" : "Show password"}
              >
                {showPassword ? <EyeOff className="h-5 w-5" /> : <Eye className="h-5 w-5" />}
              </button>
            </div>
          </div>

          {error && (
            <p className="mb-3 rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">
              {error}
            </p>
          )}
          {notice && (
            <p className="mb-3 rounded-lg bg-emerald-50 px-3 py-2 text-sm text-emerald-800">
              {notice}
            </p>
          )}

          <button
            type="submit"
            disabled={
              loading || !email || !password || (mode === "signup" && !fullName.trim())
            }
            className="inline-flex w-full items-center justify-center gap-2 rounded-lg bg-emerald-700 py-3 text-sm font-semibold text-white shadow-sm hover:bg-emerald-800 disabled:opacity-50"
          >
            {loading
              ? "Please wait..."
              : mode === "signin"
                ? "Sign in"
                : "Create account"}
            {!loading && <ArrowRight className="h-4 w-4" />}
          </button>
        </form>

        <p className="mt-5 text-center text-sm text-stone-600">
          {mode === "signin" ? (
            <>
              New here?{" "}
              <button
                type="button"
                onClick={() => setMode("signup")}
                className="font-medium text-emerald-700 hover:underline"
              >
                Create account
              </button>
            </>
          ) : (
            <>
              Already have an account?{" "}
              <button
                type="button"
                onClick={() => setMode("signin")}
                className="font-medium text-emerald-700 hover:underline"
              >
                Sign in
              </button>
            </>
          )}
        </p>
        </div>
      </section>
    </main>
  );
}
