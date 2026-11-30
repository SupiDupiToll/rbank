import { defineConfig } from "vite";
import vinext from "vinext";
import { cloudflare } from "@cloudflare/vite-plugin";
import { publicConfig } from "./lib/public-config";

export default defineConfig({
  // Die öffentlichen Stack-Werte fest zur Build-Zeit einbrennen. Sonst würden
  // ggf. veraltete Build-Umgebungsvariablen aus dem CI/Dashboard verwendet.
  define: {
    "process.env.NEXT_PUBLIC_STACK_PROJECT_ID": JSON.stringify(
      publicConfig.stackProjectId,
    ),
    "process.env.NEXT_PUBLIC_STACK_PUBLISHABLE_CLIENT_KEY": JSON.stringify(
      publicConfig.stackPublishableClientKey,
    ),
  },
  plugins: [
    vinext(),
    cloudflare({
      viteEnvironment: {
        name: "rsc",
        childEnvironments: ["ssr"],
      },
    }),
  ],
});
