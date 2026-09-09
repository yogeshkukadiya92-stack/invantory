import JsBarcode from "jsbarcode";

export interface BarcodeLabelInput {
  barcode: string;
  name?: string | null;
  price?: number | null;
}

/** Safe file name like `notebook-100pg-1234567890.png` */
export function barcodeFileName({ barcode, name }: BarcodeLabelInput) {
  const slug = String(name ?? "")
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .slice(0, 40);
  const code = String(barcode).trim().replace(/[^a-zA-Z0-9_-]/g, "");
  return `${slug ? `${slug}-` : ""}${code || "barcode"}.png`;
}

export function formatLabelPrice(price: number | null | undefined) {
  if (price === null || price === undefined || !Number.isFinite(price) || price <= 0) return "";
  return `₹${price.toLocaleString("en-IN", { maximumFractionDigits: 2 })}`;
}

function escapeHtml(value: string) {
  return value
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
}

/**
 * Stand-alone HTML document for a single printable label (used by the
 * "Print label" button). The barcode is embedded as a PNG data URL so the
 * print window needs no scripts.
 */
export function barcodeLabelHtml(input: BarcodeLabelInput, pngDataUrl: string) {
  const name = escapeHtml(String(input.name ?? "").trim());
  const price = escapeHtml(formatLabelPrice(input.price));
  return `<!doctype html>
<html><head><meta charset="utf-8"><title>Label ${escapeHtml(input.barcode)}</title>
<style>
  @page { margin: 6mm; }
  body { margin: 0; font-family: Inter, system-ui, sans-serif; display: flex; justify-content: center; }
  .label { display: inline-flex; flex-direction: column; align-items: center; padding: 6px 10px; border: 1px dashed #bbb; text-align: center; }
  .name { font-size: 12px; font-weight: 600; max-width: 260px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .price { font-size: 12px; font-weight: 500; margin-top: 2px; }
  img { display: block; margin-top: 4px; max-width: 260px; }
</style></head>
<body><div class="label">${name ? `<div class="name">${name}</div>` : ""}${price ? `<div class="price">${price}</div>` : ""}<img src="${pngDataUrl}" alt="${escapeHtml(input.barcode)}"></div>
<script>window.addEventListener("load",function(){setTimeout(function(){window.print();},50);});</script>
</body></html>`;
}

/**
 * Render the barcode (plus optional name/price header) to a PNG data URL.
 * Returns null when the barcode value is invalid for CODE128.
 */
export function renderBarcodePng(input: BarcodeLabelInput, scale = 3): string | null {
  const code = String(input.barcode).trim();
  if (!code) return null;
  const barcodeCanvas = document.createElement("canvas");
  try {
    JsBarcode(barcodeCanvas, code, {
      format: "CODE128",
      width: 2 * scale,
      height: 60 * scale,
      displayValue: true,
      fontSize: 14 * scale,
      textMargin: 4 * scale,
      margin: 8 * scale,
    });
  } catch {
    return null;
  }

  const name = String(input.name ?? "").trim();
  const price = formatLabelPrice(input.price);
  const headerLines = [name, price].filter(Boolean);
  if (headerLines.length === 0) return barcodeCanvas.toDataURL("image/png");

  const lineHeight = 18 * scale;
  const padding = 8 * scale;
  const headerHeight = headerLines.length * lineHeight + padding;
  const canvas = document.createElement("canvas");
  canvas.width = Math.max(barcodeCanvas.width, 200 * scale);
  canvas.height = barcodeCanvas.height + headerHeight;
  const ctx = canvas.getContext("2d");
  if (!ctx) return barcodeCanvas.toDataURL("image/png");
  ctx.fillStyle = "#ffffff";
  ctx.fillRect(0, 0, canvas.width, canvas.height);
  ctx.fillStyle = "#111111";
  ctx.textAlign = "center";
  ctx.textBaseline = "top";
  headerLines.forEach((line, index) => {
    ctx.font = `${index === 0 ? "600" : "500"} ${13 * scale}px Inter, system-ui, sans-serif`;
    ctx.fillText(line, canvas.width / 2, padding / 2 + index * lineHeight, canvas.width - padding * 2);
  });
  ctx.drawImage(barcodeCanvas, (canvas.width - barcodeCanvas.width) / 2, headerHeight);
  return canvas.toDataURL("image/png");
}

/** Trigger a browser download of the barcode label as PNG. */
export function downloadBarcodePng(input: BarcodeLabelInput) {
  const dataUrl = renderBarcodePng(input);
  if (!dataUrl) return false;
  const link = document.createElement("a");
  link.href = dataUrl;
  link.download = barcodeFileName(input);
  document.body.appendChild(link);
  link.click();
  link.remove();
  return true;
}

/** Open a small print window containing just this label. */
export function printBarcodeLabel(input: BarcodeLabelInput) {
  const dataUrl = renderBarcodePng(input);
  if (!dataUrl) return false;
  const popup = window.open("", "_blank", "width=420,height=320");
  if (!popup) return false;
  popup.document.open();
  popup.document.write(barcodeLabelHtml(input, dataUrl));
  popup.document.close();
  return true;
}
