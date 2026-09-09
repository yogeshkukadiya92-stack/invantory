"use client";

import { useEffect, useRef, useState } from "react";
import { BrowserMultiFormatReader, type IScannerControls } from "@zxing/browser";
import { Modal } from "@/components/DashboardUI";
import { shouldAcceptScan } from "@/lib/scan";

interface Props {
  open: boolean;
  onClose: () => void;
  /** Called for every distinct barcode read (same code is debounced). */
  onScan: (code: string) => void | Promise<void>;
  title?: string;
  description?: string;
  /** Message shown under the video after the last scan (e.g. "Added Pen ×2") */
  lastResult?: string | null;
}

export function BarcodeCameraScanner({
  open,
  onClose,
  onScan,
  title = "Scan barcode",
  description = "Barcode ne camera frame ma steady rakho — item automatic add thashe.",
  lastResult,
}: Props) {
  const videoRef = useRef<HTMLVideoElement>(null);
  const controlsRef = useRef<IScannerControls | null>(null);
  const lastScanRef = useRef<{ code: string; at: number }>({ code: "", at: 0 });
  const onScanRef = useRef(onScan);
  const [cameraError, setCameraError] = useState<string | null>(null);

  useEffect(() => {
    onScanRef.current = onScan;
  }, [onScan]);

  useEffect(() => {
    if (!open) return;
    setCameraError(null);
    lastScanRef.current = { code: "", at: 0 };
    const reader = new BrowserMultiFormatReader();
    let active = true;

    async function start() {
      if (!videoRef.current) return;
      try {
        const controls = await reader.decodeFromVideoDevice(
          undefined,
          videoRef.current,
          (result) => {
            if (!result || !active) return;
            const code = result.getText();
            const now = Date.now();
            if (!shouldAcceptScan(lastScanRef.current, code, now)) return;
            lastScanRef.current = { code: code.trim(), at: now };
            if (typeof navigator !== "undefined" && navigator.vibrate) navigator.vibrate(60);
            void onScanRef.current(code.trim());
          }
        );
        if (!active) {
          controls.stop();
          return;
        }
        controlsRef.current = controls;
      } catch {
        if (active) {
          setCameraError(
            "Camera open nathi thai. Browser ma camera permission allow karo (HTTPS jaruri che)."
          );
        }
      }
    }
    start();

    return () => {
      active = false;
      controlsRef.current?.stop();
      controlsRef.current = null;
    };
  }, [open]);

  return (
    <Modal open={open} onClose={onClose} title={title} description={description} size="sm">
      <div className="overflow-hidden rounded-lg border border-stone-200 bg-black">
        <video
          ref={videoRef}
          className="aspect-[4/3] w-full object-cover"
          muted
          playsInline
          aria-label="Camera preview for barcode scanning"
        />
      </div>
      {cameraError ? (
        <p role="alert" className="mt-3 rounded-md border border-red-200 bg-red-50 px-3 py-2 text-sm text-red-800">
          {cameraError}
        </p>
      ) : (
        <p
          role="status"
          className={`mt-3 rounded-md px-3 py-2 text-center text-sm ${
            lastResult ? "bg-emerald-50 font-medium text-emerald-800" : "bg-stone-50 text-stone-500"
          }`}
        >
          {lastResult ?? "Scan mate taiyar…"}
        </p>
      )}
      <button
        type="button"
        onClick={onClose}
        className="mt-3 w-full rounded-lg bg-emerald-700 py-2.5 text-sm font-semibold text-white hover:bg-emerald-800"
      >
        Done scanning
      </button>
    </Modal>
  );
}
