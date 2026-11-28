import {
  WALLET_ICON_PNG_BASE64,
  WALLET_LOGO_PNG_BASE64,
} from "@/lib/wallet/images.generated";

function fromBase64(value: string) {
  return Buffer.from(value, "base64");
}

/**
 * The wallet artwork is static, so the PNGs are pre-rendered by
 * `scripts/generate-wallet-images.ts`. This keeps native image libraries such
 * as sharp out of the Cloudflare Worker bundle.
 */
export function logoPng() {
  return fromBase64(WALLET_LOGO_PNG_BASE64);
}

export function iconPng() {
  return fromBase64(WALLET_ICON_PNG_BASE64);
}
