import {
  WALLET_ICON_PNG_BASE64,
  WALLET_LOGO_PNG_BASE64,
} from "@/lib/wallet/images.generated";

function fromBase64(value: string) {
  return Buffer.from(value, "base64");
}

let iconBuffer: Buffer | null = null;
let logoBuffer: Buffer | null = null;

/**
 * The wallet artwork is static, so the PNGs are pre-rendered by
 * `scripts/generate-wallet-images.ts`. This keeps native image libraries such
 * as sharp out of the Cloudflare Worker bundle.
 */
export function logoPng() {
  logoBuffer ??= fromBase64(WALLET_LOGO_PNG_BASE64);
  return logoBuffer;
}

export function iconPng() {
  iconBuffer ??= fromBase64(WALLET_ICON_PNG_BASE64);
  return iconBuffer;
}
