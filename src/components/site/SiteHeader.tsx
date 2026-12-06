import { Link, useRouterState } from "@tanstack/react-router";
import { useEffect, useRef, useState } from "react";
import { ArrowUpRight, MapPin, Menu, Phone, X } from "lucide-react";
import { Button } from "@/components/ui/button";
import { nav, profile } from "@/content/portfolio";

const LOGO_URL = "/landry-net-logo.jpg";

export function SiteHeader() {
  const [open, setOpen] = useState(false);
  const [scrolled, setScrolled] = useState(false);
  const pathname = useRouterState({ select: (s) => s.location.pathname });
  const menuRef = useRef<HTMLDivElement>(null);
  const buttonRef = useRef<HTMLButtonElement>(null);

  useEffect(() => {
    let ticking = false;
    const onScroll = () => {
      if (!ticking) {
        window.requestAnimationFrame(() => {
          setScrolled(window.scrollY > 12);
          ticking = false;
        });
        ticking = true;
      }
    };
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  useEffect(() => {
    setOpen(false);
  }, [pathname]);

  useEffect(() => {
    if (!open) return;

    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    const focusable = Array.from(
      menuRef.current?.querySelectorAll<HTMLElement>("a[href], button:not([disabled])") ?? [],
    );
    const first = focusable[0];
    const last = focusable[focusable.length - 1];
    first?.focus();

    const onOutside = (event: MouseEvent | TouchEvent) => {
      const target = event.target as Node | null;
      if (!target) return;
      if (
        menuRef.current &&
        !menuRef.current.contains(target) &&
        buttonRef.current &&
        !buttonRef.current.contains(target)
      ) {
        setOpen(false);
      }
    };
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") {
        setOpen(false);
        buttonRef.current?.focus();
        return;
      }
      if (event.key !== "Tab" || !first || !last) return;
      if (event.shiftKey && document.activeElement === first) {
        event.preventDefault();
        last.focus();
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault();
        first.focus();
      }
    };

    document.addEventListener("mousedown", onOutside);
    document.addEventListener("touchstart", onOutside, { passive: true });
    window.addEventListener("keydown", onKey);
    return () => {
      document.body.style.overflow = previousOverflow;
      document.removeEventListener("mousedown", onOutside);
      document.removeEventListener("touchstart", onOutside);
      window.removeEventListener("keydown", onKey);
    };
  }, [open]);

  const isActive = (to: string) =>
    to === "/" ? pathname === "/" : pathname === to || pathname.startsWith(`${to}/`);
  const mobileNav = nav.filter((item) => !("to" in item && item.to === "/contact"));

  return (
    <header
      className={`fixed inset-x-0 top-0 z-50 border-b border-border/80 bg-background/95 backdrop-blur-md transition-shadow duration-200 ${
        scrolled ? "shadow-xs" : ""
      }`}
    >
      <div className="mx-auto grid h-16 w-full max-w-6xl grid-cols-[minmax(0,1fr)_auto] items-center gap-3 px-4 sm:px-5 md:h-20 md:px-8">
        <Link
          to="/"
          onClick={() => setOpen(false)}
          className="flex min-w-0 items-center gap-2.5 rounded-md whitespace-nowrap focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
          aria-label="Landry Net — Accueil"
        >
          <img
            src={LOGO_URL}
            alt=""
            width={40}
            height={40}
            className="h-9 w-9 shrink-0 rounded-md sm:h-10 sm:w-10"
          />
          <span className="truncate font-sans text-lg font-bold uppercase tracking-wide sm:text-xl">
            <span className="text-primary">Landry</span>{" "}
            <span className="text-foreground">Net</span>
          </span>
        </Link>

        <nav aria-label="Navigation principale" className="hidden items-center gap-7 md:flex">
          {nav
            .filter((item) => !("to" in item && item.to === "/contact"))
            .map((item) =>
              "to" in item ? (
                <Link
                  key={item.label}
                  to={item.to}
                  className={`rounded-md text-sm font-medium transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring ${
                    isActive(item.to) ? "font-semibold text-primary" : "text-muted-foreground hover:text-foreground"
                  }`}
                >
                  {item.label}
                </Link>
              ) : (
                <Link
                  key={item.label}
                  to="/"
                  hash={item.href.slice(1)}
                  className="rounded-md text-sm font-medium text-muted-foreground transition-colors hover:text-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
                  onClick={() => {
                    const element = document.getElementById(item.href.slice(1));
                    if (element) element.scrollIntoView({ behavior: "smooth" });
                  }}
                >
                  {item.label}
                </Link>
              ),
            )}
        </nav>

        <div className="flex shrink-0 items-center gap-2.5">
          <span className="hidden sm:inline-flex">
            <Button asChild className="rounded-full bg-gradient-primary px-5 shadow-sm">
              <Link to="/contact">Nous contacter</Link>
            </Button>
          </span>

          <Button
            variant="outline"
            size="icon"
            ref={buttonRef}
            type="button"
            className={`relative flex h-11 w-11 shrink-0 items-center justify-center rounded-full border text-foreground transition-colors focus-visible:ring-2 focus-visible:ring-ring md:hidden ${
              open ? "border-primary/25 bg-accent text-primary" : "border-border bg-card hover:bg-accent"
            }`}
            aria-label={open ? "Fermer le menu" : "Ouvrir le menu"}
            aria-expanded={open}
            aria-controls="navigation-mobile"
            onClick={() => setOpen((previous) => !previous)}
          >
            {open ? <X size={20} aria-hidden="true" /> : <Menu size={20} aria-hidden="true" />}
          </Button>
        </div>
      </div>

      {open && (
        <>
          <div
            className="fixed inset-0 top-16 z-40 bg-ink/50 backdrop-blur-[2px] md:hidden"
            onClick={() => setOpen(false)}
            aria-hidden="true"
          />
          <div
            id="navigation-mobile"
            ref={menuRef}
            role="dialog"
            aria-modal="true"
            aria-label="Menu de navigation"
            className="fixed inset-x-3 top-[4.75rem] z-50 mx-auto max-h-[calc(100dvh-5.5rem)] max-w-sm overflow-y-auto rounded-3xl border border-border bg-card p-3 text-card-foreground shadow-card md:hidden"
          >
            <div className="flex items-center justify-between px-3 pb-2 pt-1">
              <p className="text-[11px] font-semibold uppercase tracking-[0.18em] text-muted-foreground">
                Navigation
              </p>
              <span className="h-px w-10 bg-border" aria-hidden="true" />
            </div>

            <nav aria-label="Navigation mobile" className="space-y-1">
              {mobileNav.map((item, index) => {
                const active = "to" in item && isActive(item.to);
                const className = `grid min-h-12 grid-cols-[auto_minmax(0,1fr)_auto] items-center gap-3 rounded-2xl px-3 py-2.5 text-[15px] font-medium transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring ${
                  active ? "bg-accent text-accent-foreground" : "text-foreground hover:bg-muted"
                }`;
                const content = (
                  <>
                    <span
                      className={`grid h-7 w-7 shrink-0 place-items-center rounded-full text-[10px] font-semibold ${
                        active ? "bg-primary text-primary-foreground" : "bg-secondary text-muted-foreground"
                      }`}
                      aria-hidden="true"
                    >
                      {String(index + 1).padStart(2, "0")}
                    </span>
                    <span className="min-w-0 truncate">{item.label}</span>
                    <ArrowUpRight
                      size={16}
                      className={`shrink-0 ${active ? "text-primary" : "text-muted-foreground"}`}
                      aria-hidden="true"
                    />
                  </>
                );

                return "to" in item ? (
                  <Link
                    key={item.label}
                    to={item.to}
                    onClick={() => setOpen(false)}
                    className={className}
                    aria-current={active ? "page" : undefined}
                  >
                    {content}
                  </Link>
                ) : (
                  <Link
                    key={item.label}
                    to="/"
                    hash={item.href.slice(1)}
                    onClick={() => {
                      setOpen(false);
                      const element = document.getElementById(item.href.slice(1));
                      if (element) element.scrollIntoView({ behavior: "smooth" });
                    }}
                    className={className}
                  >
                    {content}
                  </Link>
                );
              })}
            </nav>

            <div className="mt-3 border-t border-border pt-3">
              <Button asChild className="h-12 w-full rounded-2xl bg-gradient-primary text-[15px] shadow-sm">
                <Link
                  to="/contact"
                  onClick={() => setOpen(false)}
                  aria-current={isActive("/contact") ? "page" : undefined}
                >
                  Demander un devis
                  <ArrowUpRight size={17} aria-hidden="true" />
                </Link>
              </Button>
              <a
                href={profile.phoneHref}
                className="mt-2 flex min-h-11 items-center justify-center gap-2 rounded-xl px-3 text-sm font-medium text-muted-foreground transition-colors hover:bg-muted hover:text-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
              >
                <Phone size={15} className="shrink-0 text-primary" aria-hidden="true" />
                {profile.phone}
              </a>
              <p className="flex items-start gap-2 px-3 pb-1 pt-2 text-xs leading-relaxed text-muted-foreground">
                <MapPin size={14} className="mt-0.5 shrink-0 text-primary" aria-hidden="true" />
                <span>{profile.location}</span>
              </p>
            </div>
          </div>
        </>
      )}
    </header>
  );
}
