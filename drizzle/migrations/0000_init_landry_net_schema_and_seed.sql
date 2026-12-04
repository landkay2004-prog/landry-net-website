-- ==============================================================================
-- SCHÉMA COMPLET LANDRY NET + DONNÉES DE TEST
-- ==============================================================================

DO $$ BEGIN
  CREATE TYPE public.app_role AS ENUM ('admin');
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

-- 1. RÔLES UTILISATEURS
CREATE TABLE IF NOT EXISTS public.user_roles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  role public.app_role NOT NULL,
  UNIQUE (user_id, role)
);
GRANT SELECT ON public.user_roles TO authenticated;
GRANT ALL ON public.user_roles TO service_role;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

CREATE OR REPLACE FUNCTION public.has_role(_user_id uuid, _role public.app_role)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles
    WHERE user_id = _user_id AND role = _role
  )
$$;

REVOKE EXECUTE ON FUNCTION public.has_role(uuid, public.app_role) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.has_role(uuid, public.app_role) TO authenticated, service_role;

DROP POLICY IF EXISTS "Users read own roles" ON public.user_roles;
CREATE POLICY "Users read own roles"
  ON public.user_roles FOR SELECT TO authenticated
  USING (user_id = auth.uid());

-- 2. PROJETS / RÉALISATIONS
CREATE TABLE IF NOT EXISTS public.projects (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  slug text NOT NULL UNIQUE,
  title text NOT NULL,
  tag text NOT NULL DEFAULT '',
  intro text NOT NULL DEFAULT '',
  summary text NOT NULL DEFAULT '',
  image_url text,
  image_alt text NOT NULL DEFAULT '',
  technologies text[] NOT NULL DEFAULT '{}',
  external_url text,
  featured boolean NOT NULL DEFAULT false,
  sort_order integer NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'published')),
  content jsonb NOT NULL DEFAULT '[]'::jsonb
);
GRANT SELECT ON public.projects TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.projects TO authenticated;
GRANT ALL ON public.projects TO service_role;
ALTER TABLE public.projects ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anon reads published projects" ON public.projects;
CREATE POLICY "Anon reads published projects"
  ON public.projects FOR SELECT TO anon
  USING (status = 'published');

DROP POLICY IF EXISTS "Authenticated reads published or admin projects" ON public.projects;
CREATE POLICY "Authenticated reads published or admin projects"
  ON public.projects FOR SELECT TO authenticated
  USING (status = 'published' OR public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins insert projects" ON public.projects;
CREATE POLICY "Admins insert projects"
  ON public.projects FOR INSERT TO authenticated
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins update projects" ON public.projects;
CREATE POLICY "Admins update projects"
  ON public.projects FOR UPDATE TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins delete projects" ON public.projects;
CREATE POLICY "Admins delete projects"
  ON public.projects FOR DELETE TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

DROP TRIGGER IF EXISTS projects_updated_at ON public.projects;
CREATE TRIGGER projects_updated_at
  BEFORE UPDATE ON public.projects
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- 3. EXPÉRIENCES / RÉFÉRENCES
CREATE TABLE IF NOT EXISTS public.experiences (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  kind text NOT NULL DEFAULT 'emploi' CHECK (kind IN ('emploi', 'stage', 'formation')),
  title text NOT NULL,
  organization text NOT NULL DEFAULT '',
  period text NOT NULL DEFAULT '',
  description text NOT NULL DEFAULT '',
  sort_order integer NOT NULL DEFAULT 0,
  published boolean NOT NULL DEFAULT false
);
GRANT SELECT ON public.experiences TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.experiences TO authenticated;
GRANT ALL ON public.experiences TO service_role;
ALTER TABLE public.experiences ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anon reads published experiences" ON public.experiences;
CREATE POLICY "Anon reads published experiences"
  ON public.experiences FOR SELECT TO anon
  USING (published);

DROP POLICY IF EXISTS "Authenticated reads published or admin experiences" ON public.experiences;
CREATE POLICY "Authenticated reads published or admin experiences"
  ON public.experiences FOR SELECT TO authenticated
  USING (published OR public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins insert experiences" ON public.experiences;
CREATE POLICY "Admins insert experiences"
  ON public.experiences FOR INSERT TO authenticated
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins update experiences" ON public.experiences;
CREATE POLICY "Admins update experiences"
  ON public.experiences FOR UPDATE TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins delete experiences" ON public.experiences;
CREATE POLICY "Admins delete experiences"
  ON public.experiences FOR DELETE TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

DROP TRIGGER IF EXISTS experiences_updated_at ON public.experiences;
CREATE TRIGGER experiences_updated_at
  BEFORE UPDATE ON public.experiences
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- 4. CERTIFICATIONS & ACCRÉDITATIONS
CREATE TABLE IF NOT EXISTS public.certifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  title text NOT NULL,
  issuer text NOT NULL DEFAULT '',
  date_label text NOT NULL DEFAULT '',
  sort_order integer NOT NULL DEFAULT 0,
  published boolean NOT NULL DEFAULT false
);
GRANT SELECT ON public.certifications TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.certifications TO authenticated;
GRANT ALL ON public.certifications TO service_role;
ALTER TABLE public.certifications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anon reads published certifications" ON public.certifications;
CREATE POLICY "Anon reads published certifications"
  ON public.certifications FOR SELECT TO anon
  USING (published);

DROP POLICY IF EXISTS "Authenticated reads published or admin certifications" ON public.certifications;
CREATE POLICY "Authenticated reads published or admin certifications"
  ON public.certifications FOR SELECT TO authenticated
  USING (published OR public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins insert certifications" ON public.certifications;
CREATE POLICY "Admins insert certifications"
  ON public.certifications FOR INSERT TO authenticated
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins update certifications" ON public.certifications;
CREATE POLICY "Admins update certifications"
  ON public.certifications FOR UPDATE TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins delete certifications" ON public.certifications;
CREATE POLICY "Admins delete certifications"
  ON public.certifications FOR DELETE TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

DROP TRIGGER IF EXISTS certifications_updated_at ON public.certifications;
CREATE TRIGGER certifications_updated_at
  BEFORE UPDATE ON public.certifications
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- 5. PARAMÈTRES PUBLICS & ADMIN
CREATE TABLE IF NOT EXISTS public.app_settings (
  key text PRIMARY KEY,
  value jsonb NOT NULL DEFAULT 'true'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT ON public.app_settings TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.app_settings TO authenticated;
GRANT ALL ON public.app_settings TO service_role;
ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public reads app_settings" ON public.app_settings;
CREATE POLICY "Public reads app_settings"
  ON public.app_settings FOR SELECT TO anon
  USING (true);

DROP POLICY IF EXISTS "Authenticated reads app_settings" ON public.app_settings;
CREATE POLICY "Authenticated reads app_settings"
  ON public.app_settings FOR SELECT TO authenticated
  USING (true);

DROP POLICY IF EXISTS "Admins insert app_settings" ON public.app_settings;
CREATE POLICY "Admins insert app_settings"
  ON public.app_settings FOR INSERT TO authenticated
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins update app_settings" ON public.app_settings;
CREATE POLICY "Admins update app_settings"
  ON public.app_settings FOR UPDATE TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins delete app_settings" ON public.app_settings;
CREATE POLICY "Admins delete app_settings"
  ON public.app_settings FOR DELETE TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

-- 6. TENTATIVES DE CONNEXION
CREATE TABLE IF NOT EXISTS public.login_attempts (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  key_hash text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS login_attempts_key_time ON public.login_attempts (key_hash, created_at);
GRANT ALL ON public.login_attempts TO service_role;
ALTER TABLE public.login_attempts ENABLE ROW LEVEL SECURITY;

-- 7. MESSAGES DE CONTACT
CREATE TABLE IF NOT EXISTS public.contact_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  name text NOT NULL,
  email text NOT NULL,
  message text NOT NULL,
  status text NOT NULL DEFAULT 'unread' CHECK (status IN ('unread', 'read', 'replied')),
  replied_at timestamptz,
  reply_notes text
);
GRANT ALL ON public.contact_messages TO service_role;
GRANT SELECT, UPDATE, DELETE ON public.contact_messages TO authenticated;
ALTER TABLE public.contact_messages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins read contact_messages" ON public.contact_messages;
CREATE POLICY "Admins read contact_messages"
  ON public.contact_messages FOR SELECT TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins update contact_messages" ON public.contact_messages;
CREATE POLICY "Admins update contact_messages"
  ON public.contact_messages FOR UPDATE TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins delete contact_messages" ON public.contact_messages;
CREATE POLICY "Admins delete contact_messages"
  ON public.contact_messages FOR DELETE TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

DROP TRIGGER IF EXISTS contact_messages_updated_at ON public.contact_messages;
CREATE TRIGGER contact_messages_updated_at
  BEFORE UPDATE ON public.contact_messages
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- 8. SECRETS CHIFFRÉS, AUDIT ET MODULE IA
CREATE TABLE IF NOT EXISTS public.app_secrets (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL UNIQUE,
  label text NOT NULL,
  value_encrypted text NOT NULL,
  iv text NOT NULL,
  tag text NOT NULL,
  last4 text NOT NULL,
  key_version integer NOT NULL DEFAULT 1,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  updated_by uuid
);
GRANT ALL ON public.app_secrets TO service_role;
REVOKE ALL ON public.app_secrets FROM anon, authenticated;
ALTER TABLE public.app_secrets ENABLE ROW LEVEL SECURITY;

DROP TRIGGER IF EXISTS app_secrets_updated_at ON public.app_secrets;
CREATE TRIGGER app_secrets_updated_at
  BEFORE UPDATE ON public.app_secrets
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE IF NOT EXISTS public.audit_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  user_id uuid,
  user_email text,
  action text NOT NULL,
  target text NOT NULL,
  result text NOT NULL DEFAULT 'success' CHECK (result IN ('success', 'failure')),
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  approx_country text DEFAULT 'Inconnu',
  approx_device text DEFAULT 'Inconnu',
  ip_masked text DEFAULT 'anonyme'
);
CREATE INDEX IF NOT EXISTS idx_audit_log_created_at ON public.audit_log (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_log_action ON public.audit_log (action);
GRANT ALL ON public.audit_log TO service_role;
GRANT SELECT ON public.audit_log TO authenticated;
REVOKE INSERT, UPDATE, DELETE ON public.audit_log FROM anon, authenticated;
ALTER TABLE public.audit_log ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins read audit_log" ON public.audit_log;
CREATE POLICY "Admins read audit_log"
  ON public.audit_log FOR SELECT TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

CREATE TABLE IF NOT EXISTS public.ai_usage_daily (
  day date PRIMARY KEY DEFAULT CURRENT_DATE,
  request_count integer NOT NULL DEFAULT 0,
  token_count integer NOT NULL DEFAULT 0,
  updated_at timestamptz NOT NULL DEFAULT now()
);
GRANT ALL ON public.ai_usage_daily TO service_role;
GRANT SELECT ON public.ai_usage_daily TO authenticated;
REVOKE INSERT, UPDATE, DELETE ON public.ai_usage_daily FROM anon, authenticated;
ALTER TABLE public.ai_usage_daily ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins read ai_usage_daily" ON public.ai_usage_daily;
CREATE POLICY "Admins read ai_usage_daily"
  ON public.ai_usage_daily FOR SELECT TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

CREATE TABLE IF NOT EXISTS public.ai_skills (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text NOT NULL UNIQUE,
  title text NOT NULL,
  description text NOT NULL DEFAULT '',
  content text NOT NULL,
  is_system boolean NOT NULL DEFAULT false,
  is_active boolean NOT NULL DEFAULT true,
  version integer NOT NULL DEFAULT 1,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
GRANT ALL ON public.ai_skills TO service_role;
GRANT SELECT ON public.ai_skills TO authenticated;
REVOKE INSERT, UPDATE, DELETE ON public.ai_skills FROM anon, authenticated;
ALTER TABLE public.ai_skills ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins read ai_skills" ON public.ai_skills;
CREATE POLICY "Admins read ai_skills"
  ON public.ai_skills FOR SELECT TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

CREATE TABLE IF NOT EXISTS public.ai_skill_versions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  skill_id uuid REFERENCES public.ai_skills(id) ON DELETE CASCADE NOT NULL,
  version integer NOT NULL,
  title text NOT NULL,
  content text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid
);
GRANT ALL ON public.ai_skill_versions TO service_role;
GRANT SELECT ON public.ai_skill_versions TO authenticated;
REVOKE INSERT, UPDATE, DELETE ON public.ai_skill_versions FROM anon, authenticated;
ALTER TABLE public.ai_skill_versions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins read ai_skill_versions" ON public.ai_skill_versions;
CREATE POLICY "Admins read ai_skill_versions"
  ON public.ai_skill_versions FOR SELECT TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

-- 9. MODULE BLOG LANDRY NET
CREATE TABLE IF NOT EXISTS public.blog_posts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  published_at timestamptz,
  slug text NOT NULL UNIQUE,
  title text NOT NULL DEFAULT '',
  category text NOT NULL DEFAULT 'Technologie',
  tags text[] NOT NULL DEFAULT '{}',
  summary text NOT NULL DEFAULT '',
  content jsonb NOT NULL DEFAULT '{"version": 2, "html": ""}'::jsonb,
  cover_url text,
  cover_alt text NOT NULL DEFAULT '',
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'published')),
  featured boolean NOT NULL DEFAULT false,
  reading_time integer NOT NULL DEFAULT 1,
  sort_order integer NOT NULL DEFAULT 0,
  seo_title text NOT NULL DEFAULT '',
  seo_description text NOT NULL DEFAULT ''
);
CREATE INDEX IF NOT EXISTS idx_blog_posts_slug ON public.blog_posts (slug);
CREATE INDEX IF NOT EXISTS idx_blog_posts_status_published ON public.blog_posts (status, published_at DESC);
CREATE INDEX IF NOT EXISTS idx_blog_posts_category ON public.blog_posts (category);
GRANT SELECT ON public.blog_posts TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.blog_posts TO authenticated;
GRANT ALL ON public.blog_posts TO service_role;
ALTER TABLE public.blog_posts ENABLE ROW LEVEL SECURITY;

DROP TRIGGER IF EXISTS blog_posts_updated_at ON public.blog_posts;
CREATE TRIGGER blog_posts_updated_at
  BEFORE UPDATE ON public.blog_posts
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP POLICY IF EXISTS "Anon reads published blog posts" ON public.blog_posts;
CREATE POLICY "Anon reads published blog posts"
  ON public.blog_posts FOR SELECT TO anon
  USING (status = 'published');

DROP POLICY IF EXISTS "Authenticated reads published or admin blog posts" ON public.blog_posts;
CREATE POLICY "Authenticated reads published or admin blog posts"
  ON public.blog_posts FOR SELECT TO authenticated
  USING (status = 'published' OR public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins insert blog posts" ON public.blog_posts;
CREATE POLICY "Admins insert blog posts"
  ON public.blog_posts FOR INSERT TO authenticated
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins update blog posts" ON public.blog_posts;
CREATE POLICY "Admins update blog posts"
  ON public.blog_posts FOR UPDATE TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins delete blog posts" ON public.blog_posts;
CREATE POLICY "Admins delete blog posts"
  ON public.blog_posts FOR DELETE TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

-- 10. POLITIQUES STORAGE POUR project-images
DROP POLICY IF EXISTS "Admins upload project images" ON storage.objects;
CREATE POLICY "Admins upload project images"
  ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'project-images'
    AND public.has_role(auth.uid(), 'admin')
    AND lower(storage.extension(name)) IN ('png', 'jpg', 'jpeg', 'webp')
  );

DROP POLICY IF EXISTS "Admins update project images" ON storage.objects;
CREATE POLICY "Admins update project images"
  ON storage.objects FOR UPDATE TO authenticated
  USING (bucket_id = 'project-images' AND public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins delete project images" ON storage.objects;
CREATE POLICY "Admins delete project images"
  ON storage.objects FOR DELETE TO authenticated
  USING (bucket_id = 'project-images' AND public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins read project images" ON storage.objects;
CREATE POLICY "Admins read project images"
  ON storage.objects FOR SELECT TO authenticated
  USING (bucket_id = 'project-images' AND public.has_role(auth.uid(), 'admin'));

-- ==============================================================================
-- DONNÉES DE TEST COMPLÈTES — SITE WEB LANDRY NET
-- ==============================================================================

INSERT INTO public.projects (
  slug, title, tag, intro, summary, image_url, image_alt, technologies, external_url, featured, sort_order, status, content
) VALUES
(
  'cluster-haute-disponibilite',
  'Infrastructure haute disponibilité par cluster étendu',
  'Infrastructures',
  'Conception d''une architecture redondante multi-sites garantissant la continuité des services critiques sans interruption pour les entreprises.',
  'Une architecture en cluster étendu avec bascule automatique permettant de maintenir les services actifs même en cas de défaillance matérielle ou électrique.',
  '/images/datacenter-cluster.jpg',
  'Baie de serveurs haute disponibilité supervisée par Landry Net',
  ARRAY['Linux', 'Cluster HA', 'Virtualisation', 'Supervision']::text[],
  NULL,
  true,
  0,
  'published',
  jsonb_build_object(
    'version', 2,
    'html', '<h2>Contexte et enjeux métier</h2><p>Dans un environnement professionnel exigeant, l''indisponibilité d''un serveur principal paralyse la facturation, la messagerie et les applicatifs métiers. Landry Net a conçu une architecture de cluster étendu pour supprimer tout point de défaillance unique.</p><h2>Architecture déployée</h2><ul><li><strong>Réplication synchrone inter-nœuds</strong> : synchronisation temps réel des volumes de stockage critiques.</li><li><strong>Bascule automatique (Failover)</strong> : détection d''incident en quelques secondes et reprise transparente par le nœud secondaire.</li><li><strong>Supervision proactive</strong> : tableaux de bord et alertes instantanées sur la charge CPU, mémoire et liens réseau.</li></ul><h2>Résultats mesurés</h2><p>Continuité de service assurée lors des tests de coupure complète, maintenance matérielle à chaud sans arrêt d''exploitation et réduction drastique des temps d''indisponibilité.</p>'
  )
),
(
  'paylix',
  'PayLix — Plateforme digitale de gestion des frais scolaires',
  'Applications Web',
  'Solution web dédiée aux établissements scolaires pour automatiser l''encaissement, générer des reçus fiables et offrir une visibilité instantanée à la direction et aux parents.',
  'Digitalisation complète du suivi des paiements scolaires : finis les registres papier, les doublons et les retards de rapprochement comptable.',
  '/images/web-platform-dashboard.jpg',
  'Interface web PayLix de gestion des frais scolaires sur ordinateur et mobile',
  ARRAY['React', 'TypeScript', 'PostgreSQL', 'Tableaux de bord']::text[],
  'https://paylix-gamma.vercel.app/',
  true,
  1,
  'published',
  jsonb_build_object(
    'version', 2,
    'html', '<h2>Le défi des établissements scolaires</h2><p>De nombreuses écoles gèrent encore la trésorerie et les tranches de minerval sur cahiers ou feuilles dispersées, ce qui entraîne des erreurs de calcul et un manque de transparence pour les familles.</p><h2>La solution conçue par Landry Net</h2><ul><li><strong>Suivi par classe et par élève</strong> : état des paiements actualisé en temps réel.</li><li><strong>Reçus numériques traçables</strong> : limitation des erreurs de saisie et historique complet.</li><li><strong>Tableau de bord direction</strong> : indicateurs de recouvrement, relances ciblées et exports comptables.</li></ul><h2>Impact opérationnel</h2><p>Un gain de temps considérable pour l''administration scolaire et une relation de confiance renforcée avec les parents d''élèves.</p>'
  )
),
(
  'marketnet',
  'MarketNet — Boutiques en ligne connectées à WhatsApp',
  'E-Commerce & Web',
  'Plateforme mobile-first permettant aux commerçants de créer un catalogue en ligne en quelques minutes et de recevoir des commandes structurées directement sur WhatsApp.',
  'Un catalogue léger optimisé pour le mobile qui transforme les échanges WhatsApp dispersés en commandes claires avec variantes, quantités et montant total.',
  '/images/ecommerce-mobile-app.jpg',
  'Boutique mobile MarketNet affichant un catalogue produits connecté à WhatsApp',
  ARRAY['Mobile-first', 'Web App', 'WhatsApp API', 'Multi-devises']::text[],
  'https://appmarketnet.vercel.app/',
  true,
  2,
  'published',
  jsonb_build_object(
    'version', 2,
    'html', '<h2>Simplifier la vente en ligne en Afrique francophone</h2><p>Les commerçants vendant via leurs statuts WhatsApp perdent des heures à renvoyer des photos et à clarifier les prix, tailles et adresses. MarketNet structure le parcours d''achat sans imposer d''application lourde au client.</p><h2>Fonctionnalités clés</h2><ul><li><strong>Double affichage USD &amp; CDF</strong> selon le taux défini par le commerçant.</li><li><strong>Gestion des variantes</strong> : tailles, couleurs, stocks et photos optimisées pour connexions mobiles.</li><li><strong>Commande WhatsApp pré-remplie</strong> : récapitulatif complet prêt à confirmer en un clic.</li></ul><h2>Bénéfices pour les marchands</h2><p>Temps de réponse divisé par trois, hausse du taux de conversion et image professionnelle immédiate sur tous les réseaux sociaux.</p>'
  )
),
(
  'reseaux-pme-lubumbashi',
  'Déploiement d''infrastructures réseau sécurisées pour PME',
  'Infrastructures',
  'Câblage structuré, segmentation VLAN, Wi-Fi professionnel et équipements Cisco pour offrir aux entreprises de Lubumbashi un réseau rapide et maîtrisé.',
  'Modernisation complète de réseaux d''entreprise : couverture Wi-Fi homogène, segmentation des services et partage fiable des ressources internes.',
  '/images/cybersecurity-network.jpg',
  'Baie réseau structurée et commutateurs Cisco déployés pour PME',
  ARRAY['Cisco', 'VLAN & Routage', 'Câblage structuré', 'Wi-Fi Pro']::text[],
  NULL,
  true,
  3,
  'published',
  jsonb_build_object(
    'version', 2,
    'html', '<h2>Des fondations réseau propres et évolutives</h2><p>Landry Net accompagne les PME dans la refonte de leur réseau local : audit de l''existant, remise à niveau de la baie de brassage, séparation des flux métiers et invités, et couverture Wi-Fi professionnelle.</p><h2>Interventions réalisées</h2><ul><li>Plan d''adressage IP clair et segmentation VLAN (administration, finance, invités).</li><li>Configuration de routeurs, pare-feu et points d''accès managés.</li><li>Documentation complète du schéma réseau pour faciliter la maintenance future.</li></ul>'
  )
),
(
  'securisation-systemes-entreprise',
  'Audit cybersécurité, contrôle d''accès et sauvegardes automatisées',
  'Cybersécurité',
  'Protection globale des postes de travail, durcissement des serveurs et mise en place de sauvegardes chiffrées selon la règle 3-2-1.',
  'Réduction immédiate de la surface d''attaque grâce à des politiques d''accès strictes, un pare-feu filtrant et un plan de reprise testé.',
  '/images/cybersecurity-network.jpg',
  'Centre de contrôle cybersécurité et pare-feu d''entreprise',
  ARRAY['Pare-feu', 'Active Directory', 'Sauvegarde 3-2-1', 'Durcissement']::text[],
  NULL,
  false,
  4,
  'published',
  jsonb_build_object(
    'version', 2,
    'html', '<h2>Protéger le patrimoine numérique de l''entreprise</h2><p>Face aux ransomwares, aux pannes de disques et aux erreurs humaines, la sécurité doit être pensée de bout en bout. Landry Net déploie des mesures concrètes adaptées aux réalités des PME.</p><h2>Livrables clés</h2><ul><li>Durcissement des comptes administrateurs et gestion fine des droits d''accès.</li><li>Politique de sauvegardes automatisées locales et hors-site avec tests de restauration.</li><li>Sensibilisation des équipes aux bonnes pratiques d''hygiène numérique.</li></ul>'
  )
),
(
  'portail-suivi-logistique',
  'Portail web de suivi opérationnel et reporting terrain',
  'Applications Web',
  'Application métier sur mesure centralisant les demandes d''intervention, les stocks critiques et les rapports d''activité journaliers en temps réel.',
  'Centralisation des opérations terrain dans une interface web rapide, accessible sur ordinateur comme sur smartphone.',
  '/images/web-platform-dashboard.jpg',
  'Tableau de bord web de suivi opérationnel développé par Landry Net',
  ARRAY['TypeScript', 'API REST', 'PostgreSQL', 'Reporting']::text[],
  NULL,
  false,
  5,
  'published',
  jsonb_build_object(
    'version', 2,
    'html', '<h2>Remplacer les fichiers Excel éparpillés</h2><p>Conçu pour les équipes terrain et les responsables d''exploitation, ce portail web offre une source unique de vérité : suivi des tickets, historique des interventions et export PDF/CSV en un clic.</p><h2>Points forts</h2><ul><li>Permissions par rôle (opérateur, superviseur, direction).</li><li>Temps de chargement optimisés pour fonctionner sur réseaux mobiles.</li><li>Traçabilité complète des validations et modifications.</li></ul>'
  )
)
ON CONFLICT (slug) DO NOTHING;

INSERT INTO public.blog_posts (
  slug, title, category, tags, summary, content, cover_url, cover_alt, status, featured, reading_time, sort_order, seo_title, seo_description, published_at
) VALUES
(
  'securiser-reseau-pme-5-etapes',
  'Comment sécuriser le réseau informatique d''une PME en 5 étapes concrètes',
  'Cybersécurité',
  ARRAY['Réseaux', 'PME', 'Cybersécurité', 'Cisco']::text[],
  'Segmentation VLAN, pare-feu, gestion des comptes et sauvegardes : le plan d''action pragmatique de Landry Net pour protéger votre entreprise sans exploser votre budget.',
  jsonb_build_object(
    'version', 2,
    'html', '<h2>Pourquoi les PME sont aujourd''hui les cibles privilégiées</h2><p>Contrairement aux idées reçues, les attaques informatiques touchent massivement les petites et moyennes entreprises. Des mots de passe partagés, un Wi-Fi non segmenté ou l''absence de sauvegarde suffisent à bloquer toute une activité pendant plusieurs jours.</p><h2>1. Séparer les réseaux grâce aux VLAN</h2><p>Le Wi-Fi des visiteurs ne doit jamais partager le même réseau que les postes de comptabilité ou les serveurs internes. Une segmentation VLAN propre bloque immédiatement les mouvements latéraux.</p><h2>2. Installer un pare-feu configuré sur mesure</h2><p>Un simple routeur d''opérateur ne suffit pas. Filtrer les ports entrants/sortants, journaliser les connexions suspectes et bloquer les domaines malveillants réduit considérablement les risques.</p><h2>3. Appliquer le principe du moindre privilège</h2><p>Chaque collaborateur doit disposer de son propre compte utilisateur avec uniquement les droits nécessaires à son poste. Les comptes administrateurs restent réservés à la maintenance.</p><h2>4. Maintenir les systèmes à jour</h2><p>Planifier les mises à jour de sécurité Windows, Linux et firmwares réseau corrige la majorité des vulnérabilités exploitées automatiquement.</p><h2>5. Tester régulièrement ses sauvegardes</h2><p>Une sauvegarde non testée n''est pas une garantie. Chez Landry Net, nous vérifions systématiquement la restauration complète pour valider vos délais de reprise.</p>'
  ),
  '/images/cybersecurity-network.jpg',
  'Sécurisation d''un réseau informatique d''entreprise par Landry Net',
  'published',
  true,
  5,
  0,
  'Sécuriser le réseau informatique d''une PME en 5 étapes',
  'Découvrez les 5 actions prioritaires pour sécuriser efficacement le réseau, les postes et les données de votre PME.',
  now() - interval '3 days'
),
(
  'cluster-haute-disponibilite-continuite-service',
  'Haute disponibilité : pourquoi un cluster étendu évite les arrêts critiques',
  'Infrastructures',
  ARRAY['Haute disponibilité', 'Linux', 'Cluster', 'Serveurs']::text[],
  'Comprendre comment une architecture multi-nœuds garantit la continuité de vos services métiers face aux pannes matérielles et coupures imprévues.',
  jsonb_build_object(
    'version', 2,
    'html', '<h2>Le coût caché d''une interruption informatique</h2><p>Lorsqu''un serveur unique tombe en panne, chaque heure d''arrêt coûte en productivité, en chiffre d''affaires et en crédibilité client. La haute disponibilité transforme une urgence critique en événement transparent.</p><h2>Comment fonctionne un cluster étendu ?</h2><p>Les services sont répartis sur plusieurs serveurs physiques ou virtuels interconnectés. Un mécanisme de supervision vérifie en permanence l''état de santé de chaque nœud et bascule automatiquement le trafic si l''un d''eux ne répond plus.</p><h2>Quand passer à la haute disponibilité ?</h2><ul><li>Vos équipes dépendent d''un ERP, d''une base de données ou d''un portail interne toute la journée.</li><li>Une interruption supérieure à 30 minutes impacte directement vos clients.</li><li>Vous souhaitez réaliser des maintenances sans couper le service en journée.</li></ul>'
  ),
  '/images/datacenter-cluster.jpg',
  'Serveurs configurés en cluster haute disponibilité',
  'published',
  false,
  4,
  1,
  'Haute disponibilité par cluster étendu — Guide pratique',
  'Pourquoi et comment déployer une infrastructure haute disponibilité pour assurer la continuité de service de votre organisation.',
  now() - interval '10 days'
),
(
  'site-vitrine-ou-application-web-metier',
  'Site vitrine ou application web métier : comment choisir pour votre entreprise ?',
  'Développement Web',
  ARRAY['Web', 'Digitalisation', 'PME', 'Productivité']::text[],
  'Clarifiez vos objectifs avant d''investir : visibilité commerciale, prise de contact qualifiée ou automatisation de vos processus internes.',
  jsonb_build_object(
    'version', 2,
    'html', '<h2>Partir du besoin opérationnel, pas de la technologie</h2><p>Avant d''écrire la moindre ligne de code, il est essentiel de distinguer deux objectifs complémentaires : attirer de nouveaux clients ou optimiser votre fonctionnement quotidien.</p><h2>Le site web vitrine orienté conversion</h2><p>Idéal pour présenter votre offre, crédibiliser votre marque, apparaître sur Google et générer des demandes de devis claires via formulaire ou WhatsApp.</p><h2>L''application web métier sur mesure</h2><p>Conçue pour remplacer les tableurs lourds et les suivis papier : gestion des paiements (comme PayLix), catalogue connecté (comme MarketNet), suivi des stocks ou portail client sécurisé.</p><h2>L''approche Landry Net</h2><p>Nous concevons des plateformes rapides, lisibles sur mobile et faciles à administrer afin que votre investissement produise des résultats mesurables dès le premier mois.</p>'
  ),
  '/images/web-platform-dashboard.jpg',
  'Interface web moderne conçue pour les entreprises',
  'published',
  false,
  4,
  2,
  'Site vitrine ou application web métier : bien choisir',
  'Les critères concrets pour choisir entre un site web institutionnel et une application web métier adaptée à votre entreprise.',
  now() - interval '18 days'
),
(
  'regle-sauvegarde-3-2-1-entreprise',
  'La règle de sauvegarde 3-2-1 : le socle de votre résilience numérique',
  'Cybersécurité',
  ARRAY['Sauvegarde', 'Ransomware', 'Résilience', 'Données']::text[],
  'Trois copies, deux supports différents, une copie hors-site : comment mettre en place une politique de sauvegarde fiable et vérifiable.',
  jsonb_build_object(
    'version', 2,
    'html', '<h2>Pourquoi un simple disque dur externe ne suffit plus</h2><p>Un incendie, un vol, une surtension ou un ransomware chiffrant les lecteurs branchés peuvent détruire simultanément vos données originales et votre unique copie locale.</p><h2>Décryptage de la règle 3-2-1</h2><ul><li><strong>3 copies</strong> de vos données importantes (l''original + 2 sauvegardes).</li><li><strong>2 supports distincts</strong> (ex. serveur NAS local + stockage cloud chiffré).</li><li><strong>1 copie hors-site</strong> déconnectée du réseau local pour résister aux sinistres physiques et cyberattaques.</li></ul><h2>Automatiser pour ne jamais oublier</h2><p>L''automatisation quotidienne couplée à un rapport d''état mensuel assure que vos données restent récupérables à tout moment.</p>'
  ),
  '/images/ecommerce-mobile-app.jpg',
  'Protection et sauvegarde sécurisée des données d''entreprise',
  'published',
  false,
  3,
  3,
  'La règle de sauvegarde 3-2-1 pour protéger vos données',
  'Mettre en place une stratégie de sauvegarde 3-2-1 fiable contre les pannes matérielles et les ransomwares en entreprise.',
  now() - interval '25 days'
)
ON CONFLICT (slug) DO NOTHING;

INSERT INTO public.experiences (kind, period, title, organization, description, sort_order, published) VALUES
('emploi', '2025 — Aujourd''hui', 'Direction technique & Ingénierie IT', 'Landry Net · Lubumbashi', 'Accompagnement des organisations : déploiement d''infrastructures réseaux, cybersécurité opérationnelle et conception de sites et applications web.', 0, true),
('emploi', '2025 — 2026', 'Ingénierie Réseaux & Cybersécurité', 'XSECURITY', 'Conception et sécurisation de réseaux PME, durcissement de postes, sauvegardes automatisées et support d''infrastructure.', 1, true),
('formation', '2022 — 2026', 'Licence en Administration des Systèmes & Réseaux', 'Université Don Bosco de Lubumbashi', 'Spécialisation en architectures Cisco, serveurs Linux/Windows, virtualisation et clusters haute disponibilité.', 2, true),
('stage', '2025', 'Intervention & Maintenance Systèmes', 'INPP — Direction Provinciale', 'Support technique utilisateurs, maintenance matérielle et fiabilisation des postes et équipements réseau.', 3, true);

INSERT INTO public.certifications (title, issuer, date_label, sort_order, published) VALUES
('Cisco CCNA — Réseaux, Routage & Commutation', 'Cisco Networking Academy', '2025', 0, true),
('Administration Systèmes Linux & Haute Disponibilité', 'Université Don Bosco de Lubumbashi', '2026', 1, true),
('Sécurité des Infrastructures & Protection des Données', 'Parcours Cybersécurité Appliquée', '2025', 2, true),
('Développement Web Full-Stack TypeScript & SQL', 'Ingénierie Web Moderne', '2026', 3, true);

INSERT INTO public.app_settings (key, value) VALUES
(
  'partner_brands',
  '[
    {"id":"brand-xsecurity","name":"XSECURITY","logo_url":null,"published":true,"sort_order":0},
    {"id":"brand-inpp","name":"INPP","logo_url":null,"published":true,"sort_order":1},
    {"id":"brand-cnss","name":"CNSS","logo_url":null,"published":true,"sort_order":2},
    {"id":"brand-donbosco","name":"Université Don Bosco","logo_url":null,"published":true,"sort_order":3},
    {"id":"brand-paylix","name":"PayLix","logo_url":null,"published":true,"sort_order":4},
    {"id":"brand-cisco","name":"Cisco Networking","logo_url":null,"published":true,"sort_order":5}
  ]'::jsonb
),
(
  'gallery_immersion',
  '[
    {"id":"imm-1","title":"Déploiement et brassage d''infrastructures réseau PME","tag":"Infrastructures","image_url":"/images/cybersecurity-network.jpg","image_alt":"Baie réseau structurée déployée par Landry Net","published":true,"sort_order":0},
    {"id":"imm-2","title":"Supervision de clusters haute disponibilité Linux","tag":"Systèmes","image_url":"/images/datacenter-cluster.jpg","image_alt":"Serveurs et supervision haute disponibilité","published":true,"sort_order":1},
    {"id":"imm-3","title":"Conception d''interfaces web et tableaux de bord métier","tag":"Développement Web","image_url":"/images/web-platform-dashboard.jpg","image_alt":"Application web moderne sur écran d''ordinateur","published":true,"sort_order":2}
  ]'::jsonb
)
ON CONFLICT (key) DO NOTHING;

INSERT INTO public.contact_messages (name, email, message, status) VALUES
(
  'Patrick Mwamba',
  'p.mwamba@katanga-logistique.cd',
  E'[Objet : Audit réseau et sécurisation Wi-Fi]\n\nBonjour l''équipe Landry Net, nous souhaitons sécuriser notre réseau interne de 35 postes à Lubumbashi et mettre en place des sauvegardes automatisées. Pouvez-vous nous proposer un rendez-vous cette semaine ?',
  'unread'
),
(
  'Claire Kalenga',
  'direction@complexe-avenir.cd',
  E'[Objet : Déploiement plateforme gestion scolaire]\n\nBonjour, nous avons découvert PayLix sur votre site et aimerions planifier une démonstration pour notre établissement scolaire dès le mois prochain.',
  'read'
);
