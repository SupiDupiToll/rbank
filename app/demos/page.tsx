import { DemoShell } from "@/components/demos/demo-shell";

export const metadata = {
  title: "RBank Demo – Online Banking zum Ausprobieren",
  description:
    "Interaktive Online-Banking-Demo mit Beispieldaten. Überweisungen, Kredite und Checkout lassen sich durchklicken, werden aber nicht ausgeführt.",
};

type DemosPageProps = {
  searchParams: Promise<{ view?: string; mode?: string; embed?: string }>;
};

export default async function DemosPage({ searchParams }: DemosPageProps) {
  const params = await searchParams;

  return (
    <DemoShell
      initialView={params.view}
      initialMode={params.mode}
      embed={params.embed === "1"}
    />
  );
}
