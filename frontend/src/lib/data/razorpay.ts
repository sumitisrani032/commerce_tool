"use server";

import { getConfig } from "@/lib/spree/config";
import { getAccessToken, getCartToken } from "@/lib/spree/cookies";
import { actionResult } from "./utils";

/**
 * Server actions for the custom Razorpay flow. These hit the app-specific
 * endpoints added to the Spree v3 Storefront API (see backend
 * app/controllers/spree/api/v3/store/carts/razorpay_controller.rb), which the
 * @spree/sdk client doesn't know about — so we call them with a raw fetch,
 * authenticated by the publishable key + cart token (mirroring CartResolvable).
 */

export type RazorpayOrderData = {
  razorpay_order_id: string;
  key_id: string;
  amount: number;
  currency: string;
  order_number: string;
};

async function razorpayFetch(
  path: string,
  body: Record<string, unknown>,
): Promise<unknown> {
  const { baseUrl, publishableKey } = getConfig();
  const cartToken = await getCartToken();
  const accessToken = await getAccessToken();

  const headers: Record<string, string> = {
    "Content-Type": "application/json",
    Accept: "application/json",
    "X-Spree-Api-Key": publishableKey,
  };
  if (cartToken) headers["X-Spree-Token"] = cartToken;
  if (accessToken) headers.Authorization = `Bearer ${accessToken}`;

  const res = await fetch(`${baseUrl}${path}`, {
    method: "POST",
    headers,
    body: JSON.stringify(body),
    cache: "no-store",
  });

  const text = await res.text();
  const json = text ? JSON.parse(text) : {};
  if (!res.ok) {
    const message =
      (json && (json.error || json.message)) ||
      `Request failed (${res.status})`;
    throw new Error(message);
  }
  return json;
}

/** Create a Razorpay order for the cart's outstanding balance. */
export async function createRazorpayOrder(cartId: string) {
  return actionResult(
    async () =>
      (await razorpayFetch(
        `/api/v3/store/carts/${cartId}/razorpay/order`,
        {},
      )) as RazorpayOrderData,
    "Failed to start Razorpay payment",
  );
}

/** Verify the Razorpay Checkout signature and record the payment server-side. */
export async function confirmRazorpayPayment(
  cartId: string,
  params: {
    razorpay_order_id: string;
    razorpay_payment_id: string;
    razorpay_signature: string;
  },
) {
  return actionResult(async () => {
    await razorpayFetch(
      `/api/v3/store/carts/${cartId}/razorpay/confirm`,
      params,
    );
    return {};
  }, "Failed to confirm Razorpay payment");
}
