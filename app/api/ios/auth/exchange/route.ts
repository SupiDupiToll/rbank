import { NextResponse } from "next/server";
import { z } from "zod";
import { enforceRateLimit, getRequestIp, jsonError, parseJsonBody, safeRoute } from "@/lib/api-helpers";
import { IOS_AUTH_CODE_PATTERN, consumeIosAuthHandoff } from "@/lib/ios-auth-handoff";
import { rateLimitPolicies } from "@/lib/rate-limit";

const bodySchema = z.object({
  code: z.string().regex(IOS_AUTH_CODE_PATTERN),
});

export async function POST(request: Request) {
  return safeRoute(async () => {
    const rateLimitError = await enforceRateLimit(
      request,
      rateLimitPolicies.auth,
      `ios-login:${getRequestIp(request)}`,
    );
    if (rateLimitError) return rateLimitError;

    const { code } = await parseJsonBody(request, bodySchema);
    const handoff = await consumeIosAuthHandoff(code);

    if (!handoff) {
      return jsonError("Der Anmeldecode ist ungueltig oder abgelaufen.", 401);
    }

    const response = NextResponse.json({
      success: true,
      cookies: handoff.cookies,
    });
    response.headers.set("Cache-Control", "no-store");

    for (const cookie of handoff.cookies) {
      response.headers.append(
        "Set-Cookie",
        `${cookie.name}=${cookie.value}; Path=/; Secure; HttpOnly; SameSite=Lax`,
      );
    }

    return response;
  });
}
