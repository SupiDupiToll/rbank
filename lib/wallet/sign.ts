import { createHash, createPrivateKey, privateEncrypt, constants as cryptoConstants } from "node:crypto";
import forge from "node-forge";
import { walletConfig } from "@/lib/wallet/config";
import { buildZip } from "@/lib/wallet/zip";

const SHA256_DIGEST_INFO_PREFIX = Buffer.from(
  "3031300d060960864801650304020105000420",
  "hex",
);

export function isPassSigningConfigured() {
  const hasCert = Boolean(
    walletConfig.passCertPem || walletConfig.passCertPath,
  );
  const hasKey = Boolean(
    walletConfig.passKeyPem ||
      walletConfig.passKeyPath ||
      walletConfig.passCertPath,
  );
  const hasWwdr = Boolean(
    walletConfig.wwdrCertPem || walletConfig.wwdrCertPath,
  );

  return hasCert && hasKey && hasWwdr;
}

function createManifest(files: Array<{ name: string; data: Buffer }>) {
  const hashes: Record<string, string> = {};
  for (const file of files) {
    hashes[file.name] = createHash("sha1").update(file.data).digest("hex");
  }
  return JSON.stringify(hashes);
}

function normalizePem(value: string) {
  return value.replace(/\\n/g, "\n");
}

async function loadPem(content: string | undefined, path: string | undefined) {
  if (content) {
    return normalizePem(content);
  }

  if (!path) {
    throw new Error(
      "Apple-Wallet-Zertifikat fehlt. Setze die PEM-Inhalte als Umgebungsvariablen.",
    );
  }

  if (typeof process === "undefined" || !process.versions?.node) {
    throw new Error(
      `Apple Wallet: "${path}" kann in dieser Laufzeit nicht gelesen werden. Setze stattdessen die PEM-Inhalte als Umgebungsvariablen.`,
    );
  }

  const { promises: fs } = await import("node:fs");
  return fs.readFile(path, "utf8");
}

function parseForgePrivateKey(pem: string, password: string | undefined) {
  if (password) {
    const decrypted = forge.pki.decryptRsaPrivateKey(pem, password);
    if (decrypted) {
      return decrypted;
    }
  }

  return forge.pki.privateKeyFromPem(pem);
}

/**
 * Nutzt die native RSA-Signatur aus node:crypto (BoringSSL), statt die
 * teure pure-JS-Modulpotenzierung von node-forge. forge erstellt weiterhin
 * die ASN.1/PKCS#7-Struktur.
 */
function createSigningKey(pem: string, password: string | undefined) {
  let nativeKey;
  try {
    nativeKey = password
      ? createPrivateKey({ key: pem, format: "pem", passphrase: password })
      : createPrivateKey(pem);
  } catch {
    return parseForgePrivateKey(pem, password);
  }

  return {
    sign(md: { digest(): { getBytes(): string } }) {
      const digest = Buffer.from(md.digest().getBytes(), "binary");
      const digestInfo = Buffer.concat([SHA256_DIGEST_INFO_PREFIX, digest]);
      return privateEncrypt(
        { key: nativeKey, padding: cryptoConstants.RSA_PKCS1_PADDING },
        digestInfo,
      ).toString("binary");
    },
  };
}

async function signManifest(manifestJson: string) {
  const keyPath =
    walletConfig.passKeyPath ??
    (walletConfig.passCertPath
      ? walletConfig.passCertPath.replace(/\.crt$/i, ".key")
      : "");

  if (!keyPath && !walletConfig.passKeyPem) {
    throw new Error(
      "APPLE_WALLET_PASS_KEY_PATH oder APPLE_WALLET_PASS_KEY_PEM fehlt.",
    );
  }

  const [certPem, keyPem, wwdrPem] = await Promise.all([
    loadPem(walletConfig.passCertPem, walletConfig.passCertPath),
    loadPem(walletConfig.passKeyPem, keyPath),
    loadPem(walletConfig.wwdrCertPem, walletConfig.wwdrCertPath),
  ]);

  const certificate = forge.pki.certificateFromPem(certPem);
  const privateKey = createSigningKey(
    keyPem,
    walletConfig.passCertPassword || undefined,
  );

  const wwdrCertificate = forge.pki.certificateFromPem(wwdrPem);

  const p7 = forge.pkcs7.createSignedData();
  p7.content = forge.util.createBuffer(manifestJson);
  p7.addCertificate(certificate);
  p7.addCertificate(wwdrCertificate);
  p7.addSigner({
    key: privateKey as unknown as forge.pki.rsa.PrivateKey,
    certificate,
    digestAlgorithm: forge.pki.oids.sha256,
    authenticatedAttributes: [
      { type: forge.pki.oids.contentType, value: forge.pki.oids.data },
      { type: forge.pki.oids.messageDigest },
      { type: forge.pki.oids.signingTime, value: new Date() as unknown as string },
    ],
  });
  p7.sign({ detached: true });

  const der = forge.asn1.toDer(p7.toAsn1()).getBytes();
  return Buffer.from(der, "binary");
}

export async function buildPkpass(
  passJson: unknown,
  images: Array<{ name: string; data: Buffer }>,
) {
  const files = [
    { name: "pass.json", data: Buffer.from(JSON.stringify(passJson)) },
    ...images,
  ];

  const manifestJson = createManifest(files);
  const manifestFile = { name: "manifest.json", data: Buffer.from(manifestJson) };

  const zipFiles: Array<{ name: string; data: Buffer }> = [
    ...files,
    manifestFile,
  ];

  if (isPassSigningConfigured()) {
    const signature = await signManifest(manifestJson);
    zipFiles.push({ name: "signature", data: signature });
    return { buffer: buildZip(zipFiles), unsigned: false };
  }

  console.warn(
    "Apple Wallet: Keine Pass-Zertifikate konfiguriert – .pkpass wird UNSIGNIERT erzeugt (nur fuer Entwicklung).",
  );
  return { buffer: buildZip(zipFiles), unsigned: true };
}
