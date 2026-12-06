import { createFileRoute, Link } from "@tanstack/react-router";
import { ShieldX } from "lucide-react";
import { Button } from "@/components/ui/button";
import { SiteLayout, siteContainer } from "@/components/site/SiteLayout";
import { siteHead } from "@/lib/site-head";

export const Route = createFileRoute("/acces-refuse")({
  head: () => ({
    meta: [
      ...siteHead(
        "Accès refusé",
        "Cette page explique que les droits administrateur sont nécessaires pour gérer Landry Net.",
      ).meta,
      { name: "robots", content: "noindex, nofollow" },
    ],
  }),
  component: AccesRefusePage,
});

function AccesRefusePage() {
  return (
    <SiteLayout>
      <section className={`${siteContainer} flex min-h-[65vh] items-center justify-center py-16`}>
        <div className="w-full max-w-lg rounded-3xl border border-border bg-card p-8 text-center shadow-card md:p-10">
          <div className="mx-auto grid h-14 w-14 place-items-center rounded-2xl bg-destructive/10 text-destructive">
            <ShieldX className="h-6 w-6" aria-hidden="true" />
          </div>
          <h1 className="mt-6 font-serif text-3xl font-medium">Accès non autorisé</h1>
          <p className="mt-4 leading-relaxed text-muted-foreground">
            Votre compte ne dispose pas des droits nécessaires pour gérer le contenu du site.
          </p>
          <Button asChild variant="outline" className="mt-8 rounded-full">
            <Link to="/">Retour à l’accueil</Link>
          </Button>
        </div>
      </section>
    </SiteLayout>
  );
}
