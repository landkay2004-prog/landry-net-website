import { createFileRoute, Link } from "@tanstack/react-router";
import { LogIn } from "lucide-react";
import { Button } from "@/components/ui/button";
import { SiteLayout, siteContainer } from "@/components/site/SiteLayout";
import { siteHead } from "@/lib/site-head";

export const Route = createFileRoute("/connexion-requise")({
  head: () => ({
    meta: [
      ...siteHead(
        "Connexion requise",
        "Connectez-vous pour accéder à l’espace d’administration de Landry Net.",
      ).meta,
      { name: "robots", content: "noindex, nofollow" },
    ],
  }),
  component: ConnexionRequisePage,
});

function ConnexionRequisePage() {
  return (
    <SiteLayout>
      <section className={`${siteContainer} flex min-h-[65vh] items-center justify-center py-16`}>
        <div className="w-full max-w-lg rounded-3xl border border-border bg-card p-8 text-center shadow-card md:p-10">
          <div className="mx-auto grid h-14 w-14 place-items-center rounded-2xl bg-primary/10 text-primary">
            <LogIn className="h-6 w-6" aria-hidden="true" />
          </div>
          <h1 className="mt-6 font-serif text-3xl font-medium">Connexion requise</h1>
          <p className="mt-4 leading-relaxed text-muted-foreground">
            Cet espace est réservé à l’administration du site. Connectez-vous pour continuer.
          </p>
          <div className="mt-8 flex flex-col justify-center gap-3 sm:flex-row">
            <Button asChild className="rounded-full bg-gradient-primary">
              <Link to="/admin/login">Se connecter</Link>
            </Button>
            <Button asChild variant="outline" className="rounded-full">
              <Link to="/">Retour au site</Link>
            </Button>
          </div>
        </div>
      </section>
    </SiteLayout>
  );
}
