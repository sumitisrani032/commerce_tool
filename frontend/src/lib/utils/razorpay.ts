/**
 * Client-side helpers for Razorpay Checkout (checkout.js).
 *
 * Razorpay is not a Spree PaymentSession gateway — payment is collected in a
 * Razorpay-hosted modal opened in the browser. These helpers load the SDK once
 * and wrap the callback-based modal in a promise so the checkout submit flow
 * can `await` the result. See `src/lib/data/razorpay.ts` for the server side.
 */

const CHECKOUT_SRC = "https://checkout.razorpay.com/v1/checkout.js";

type RazorpaySuccess = {
  razorpay_payment_id: string;
  razorpay_order_id: string;
  razorpay_signature: string;
};

interface RazorpayInstance {
  open: () => void;
  on: (event: string, handler: (response: unknown) => void) => void;
}

interface RazorpayConstructor {
  new (options: Record<string, unknown>): RazorpayInstance;
}

declare global {
  interface Window {
    Razorpay?: RazorpayConstructor;
  }
}

/** Inject the Razorpay Checkout script once; resolves when it's ready. */
export function loadRazorpayCheckout(): Promise<void> {
  return new Promise((resolve, reject) => {
    if (typeof window === "undefined") {
      reject(new Error("Razorpay can only load in the browser"));
      return;
    }
    if (window.Razorpay) {
      resolve();
      return;
    }
    const existing = document.querySelector<HTMLScriptElement>(
      `script[src="${CHECKOUT_SRC}"]`,
    );
    if (existing) {
      existing.addEventListener("load", () => resolve());
      existing.addEventListener("error", () =>
        reject(new Error("Failed to load Razorpay Checkout")),
      );
      return;
    }
    const script = document.createElement("script");
    script.src = CHECKOUT_SRC;
    script.async = true;
    script.onload = () => resolve();
    script.onerror = () =>
      reject(new Error("Failed to load Razorpay Checkout"));
    document.body.appendChild(script);
  });
}

export interface OpenRazorpayParams {
  keyId: string;
  razorpayOrderId: string;
  amount: number;
  currency: string;
  name: string;
  description?: string;
  prefill?: { name?: string; email?: string; contact?: string };
}

export type RazorpayResult =
  | { status: "success"; data: RazorpaySuccess }
  | { status: "dismissed" }
  | { status: "error"; error: string };

/**
 * Open the Razorpay Checkout modal and resolve with the outcome:
 *  - success: signed payment fields to verify server-side
 *  - dismissed: the shopper closed the modal (not an error)
 *  - error: SDK/initialisation failure
 */
export async function openRazorpayCheckout(
  params: OpenRazorpayParams,
): Promise<RazorpayResult> {
  try {
    await loadRazorpayCheckout();
  } catch (e) {
    return {
      status: "error",
      error: e instanceof Error ? e.message : "Failed to load Razorpay",
    };
  }

  if (!window.Razorpay) {
    return { status: "error", error: "Razorpay Checkout is unavailable" };
  }

  return new Promise<RazorpayResult>((resolve) => {
    let settled = false;
    const finish = (result: RazorpayResult) => {
      if (settled) return;
      settled = true;
      resolve(result);
    };

    const rzp = new window.Razorpay!({
      key: params.keyId,
      order_id: params.razorpayOrderId,
      amount: params.amount,
      currency: params.currency,
      name: params.name,
      description: params.description,
      prefill: params.prefill,
      handler: (response: unknown) => {
        const r = response as Partial<RazorpaySuccess>;
        if (
          r.razorpay_payment_id &&
          r.razorpay_order_id &&
          r.razorpay_signature
        ) {
          finish({ status: "success", data: r as RazorpaySuccess });
        } else {
          finish({ status: "error", error: "Incomplete Razorpay response" });
        }
      },
      modal: {
        ondismiss: () => finish({ status: "dismissed" }),
      },
    });

    rzp.on("payment.failed", (response: unknown) => {
      const err = (response as { error?: { description?: string } }).error;
      finish({ status: "error", error: err?.description ?? "Payment failed" });
    });

    rzp.open();
  });
}
