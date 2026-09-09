import { afterEach, describe, expect, it, vi } from "vitest";
import {
  barcodeFileName,
  barcodeLabelHtml,
  downloadBarcodePng,
  formatLabelPrice,
  printBarcodeLabel,
  renderBarcodePng,
} from "./barcode";

vi.mock("jsbarcode", () => ({
  default: (canvas: HTMLCanvasElement, code: string) => {
    if (code === "INVALID") throw new Error("invalid");
    canvas.width = 120;
    canvas.height = 60;
  },
}));

const originalGetContext = HTMLCanvasElement.prototype.getContext;
const originalToDataURL = HTMLCanvasElement.prototype.toDataURL;

function stubCanvas(context: Partial<CanvasRenderingContext2D> | null = {}) {
  HTMLCanvasElement.prototype.getContext = vi.fn(() =>
    context === null
      ? null
      : ({
          fillRect: vi.fn(),
          fillText: vi.fn(),
          drawImage: vi.fn(),
          ...context,
        } as unknown as CanvasRenderingContext2D)
  ) as typeof HTMLCanvasElement.prototype.getContext;
  HTMLCanvasElement.prototype.toDataURL = vi.fn(() => "data:image/png;base64,AAA");
}

afterEach(() => {
  HTMLCanvasElement.prototype.getContext = originalGetContext;
  HTMLCanvasElement.prototype.toDataURL = originalToDataURL;
  vi.restoreAllMocks();
});

describe("barcodeFileName", () => {
  it("slugifies the product name and appends the barcode", () => {
    expect(barcodeFileName({ barcode: "8901234567890", name: "Navneet Notebook 100pg" })).toBe(
      "navneet-notebook-100pg-8901234567890.png"
    );
  });

  it("falls back to the barcode alone when no name is given", () => {
    expect(barcodeFileName({ barcode: "ABC-123" })).toBe("ABC-123.png");
  });

  it("uses a generic name when the barcode has no safe characters", () => {
    expect(barcodeFileName({ barcode: "###" })).toBe("barcode.png");
  });
});

describe("formatLabelPrice", () => {
  it("formats positive prices in INR", () => {
    expect(formatLabelPrice(1250)).toBe("₹1,250");
    expect(formatLabelPrice(99.5)).toBe("₹99.5");
  });

  it("returns an empty string for missing, zero, or invalid prices", () => {
    expect(formatLabelPrice(null)).toBe("");
    expect(formatLabelPrice(undefined)).toBe("");
    expect(formatLabelPrice(0)).toBe("");
    expect(formatLabelPrice(Number.NaN)).toBe("");
  });
});

describe("barcodeLabelHtml", () => {
  it("embeds the image and escapes text content", () => {
    const html = barcodeLabelHtml(
      { barcode: "123", name: "<Pen> & \"Ink\"", price: 20 },
      "data:image/png;base64,XYZ"
    );
    expect(html).toContain('src="data:image/png;base64,XYZ"');
    expect(html).toContain("&lt;Pen&gt; &amp; &quot;Ink&quot;");
    expect(html).toContain("₹20");
    expect(html).toContain("window.print()");
  });

  it("omits name and price blocks when they are empty", () => {
    const html = barcodeLabelHtml({ barcode: "123" }, "data:x");
    expect(html).not.toContain('class="name"');
    expect(html).not.toContain('class="price"');
  });
});

describe("renderBarcodePng", () => {
  it("returns null for an empty barcode", () => {
    expect(renderBarcodePng({ barcode: "   " })).toBeNull();
  });

  it("returns null when JsBarcode rejects the value", () => {
    stubCanvas();
    expect(renderBarcodePng({ barcode: "INVALID" })).toBeNull();
  });

  it("returns the bare barcode when there is no header text", () => {
    stubCanvas();
    expect(renderBarcodePng({ barcode: "123" })).toBe("data:image/png;base64,AAA");
    expect(HTMLCanvasElement.prototype.getContext).not.toHaveBeenCalled();
  });

  it("draws a header with the name and price when provided", () => {
    stubCanvas();
    const result = renderBarcodePng({ barcode: "123", name: "Pen", price: 10 });
    expect(result).toBe("data:image/png;base64,AAA");
    const ctx = (HTMLCanvasElement.prototype.getContext as ReturnType<typeof vi.fn>).mock.results[0]
      .value as { fillText: ReturnType<typeof vi.fn>; drawImage: ReturnType<typeof vi.fn> };
    expect(ctx.fillText).toHaveBeenCalledTimes(2);
    expect(ctx.drawImage).toHaveBeenCalledTimes(1);
  });

  it("falls back to the bare barcode when a 2D context is unavailable", () => {
    stubCanvas(null);
    expect(renderBarcodePng({ barcode: "123", name: "Pen" })).toBe("data:image/png;base64,AAA");
  });
});

describe("downloadBarcodePng", () => {
  it("creates and clicks a download link", () => {
    stubCanvas();
    const click = vi.spyOn(HTMLAnchorElement.prototype, "click").mockImplementation(() => undefined);
    expect(downloadBarcodePng({ barcode: "123", name: "Pen" })).toBe(true);
    expect(click).toHaveBeenCalledTimes(1);
    expect(document.querySelector("a[download]")).toBeNull();
  });

  it("returns false when the barcode cannot be rendered", () => {
    stubCanvas();
    expect(downloadBarcodePng({ barcode: "INVALID" })).toBe(false);
  });
});

describe("printBarcodeLabel", () => {
  it("writes the label HTML into a popup window", () => {
    stubCanvas();
    const doc = { open: vi.fn(), write: vi.fn(), close: vi.fn() };
    vi.spyOn(window, "open").mockReturnValue({ document: doc } as unknown as Window);
    expect(printBarcodeLabel({ barcode: "123", name: "Pen" })).toBe(true);
    expect(doc.write).toHaveBeenCalledWith(expect.stringContaining("data:image/png;base64,AAA"));
    expect(doc.close).toHaveBeenCalled();
  });

  it("returns false when the popup is blocked", () => {
    stubCanvas();
    vi.spyOn(window, "open").mockReturnValue(null);
    expect(printBarcodeLabel({ barcode: "123" })).toBe(false);
  });

  it("returns false for an invalid barcode without opening a window", () => {
    stubCanvas();
    const open = vi.spyOn(window, "open");
    expect(printBarcodeLabel({ barcode: "INVALID" })).toBe(false);
    expect(open).not.toHaveBeenCalled();
  });
});
