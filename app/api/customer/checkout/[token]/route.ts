import { NextResponse } from "next/server";
import {
  enforceRateLimit,
  jsonError,
  requireCustomer,
  safeRoute,
} from "@/lib/api-helpers";
import {
  getPaymentSessionByToken,
  serializePaymentSession,
} from "@/lib/payment-gateway";
import { rateLimitPolicies } from "@/lib/rate-limit";
import { paymentTokenSchema } from "@/lib/security";

type Params = {
  params: Promise<{ token: string }>;
};

/**
 * Liefert die oeffentlichen Eckdaten einer Checkout-Session, damit ein
 * gescannter Haendler-QR-Code nativ in der App angezeigt werden kann, ohne
 * auf /pay/[token] weiterzuleiten.
 */
export async function GET(request: Request, context: Params) {
  return safeRoute(async () => {
    const { error, user } = await requireCustomer();
    if (error || !user) return error;

    const rateLimitError = await enforceRateLimit(
      request,
      rateLimitPolicies.customerApi,
      user.id,
    );
    if (rateLimitError) return rateLimitError;

    const { token } = await context.params;
    const parsedToken = paymentTokenSchema.safeParse(token);
    if (!parsedToken.success) {
      return jsonError("Checkout wurde nicht gefunden.", 404);
    }

    const session = await getPaymentSessionByToken(parsedToken.data);
    if (!session) {
      return jsonError("Checkout wurde nicht gefunden.", 404);
    }

    const serialized = serializePaymentSession(session);

    return NextResponse.json({
      status: serialized.status,
      amount: serialized.amount,
      currency: serialized.currency,
      description: serialized.description,
      merchantName: serialized.merchant.name,
      donationBoxName: serialized.donationBoxName,
      expiresAt: serialized.expiresAt,
    });
  });
}
