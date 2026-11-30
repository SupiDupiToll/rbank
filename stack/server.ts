import { StackServerApp } from "@stackframe/stack";
import { env } from "@/lib/env";
import { publicEnv } from "@/lib/public-env";

export const stackServerApp = new StackServerApp({
  projectId: publicEnv.NEXT_PUBLIC_STACK_PROJECT_ID,
  publishableClientKey: publicEnv.NEXT_PUBLIC_STACK_PUBLISHABLE_CLIENT_KEY,
  secretServerKey: env.STACK_SECRET_SERVER_KEY,
  tokenStore: "nextjs-cookie",
  urls: {
    home: "/",
    signIn: "/handler/sign-in",
    signUp: "/handler/sign-up",
    signOut: "/handler/sign-out",
    accountSettings: "/dashboard/settings",
    afterSignIn: "/auth/finish",
    afterSignOut: "/handler/sign-in",
  },
});
