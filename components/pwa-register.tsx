"use client";

import { useEffect } from "react";

/**
 * Registers the static service worker that ships in `public/sw.js`.
 *
 * next-pwa used to generate this file through webpack. vinext is Vite-based and
 * ignores webpack plugins, so the service worker is now a plain static asset.
 */
export function PwaRegister() {
  useEffect(() => {
    if (process.env.NODE_ENV !== "production") {
      return;
    }

    if (!("serviceWorker" in navigator)) {
      return;
    }

    const register = () => {
      navigator.serviceWorker.register("/sw.js").catch((error) => {
        console.error("Service worker registration failed", error);
      });
    };

    if (document.readyState === "complete") {
      register();
      return;
    }

    window.addEventListener("load", register, { once: true });
    return () => window.removeEventListener("load", register);
  }, []);

  return null;
}
