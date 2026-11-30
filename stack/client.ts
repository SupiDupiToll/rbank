import { StackClientApp } from "@stackframe/stack";
import { publicEnv } from "@/lib/public-env";

export const stackClientApp = new StackClientApp({
  // Explizit setzen: Die Default-Getter des SDK lesen `process.env` nur, wenn
  // `process` existiert. Im Browser ist das nicht der Fall und Vite inlined
  // die Werte hinter genau dieser Prüfung – dadurch käme sonst `undefined` an.
  projectId: publicEnv.NEXT_PUBLIC_STACK_PROJECT_ID,
  publishableClientKey: publicEnv.NEXT_PUBLIC_STACK_PUBLISHABLE_CLIENT_KEY,
  tokenStore: "nextjs-cookie",
  urls: {
    home: "/",
    signIn: "/handler/sign-in",
    signUp: "/handler/sign-up",
    signOut: "/handler/sign-out",
    accountSettings: "/handler/account-settings",
    afterSignIn: "/auth/finish",
    afterSignOut: "/handler/sign-in"
  }
});
