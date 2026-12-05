-- Expand only: existing users, sessions and refresh families remain unchanged.
CREATE TABLE legal_documents (
  id uuid PRIMARY KEY,
  type text NOT NULL CHECK (type IN ('terms','privacy','community_guidelines')),
  version varchar(64) NOT NULL CHECK (version ~ '^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$'),
  effective_date date NOT NULL,
  published_at timestamptz(3),
  created_at timestamptz(3) NOT NULL DEFAULT now(),
  UNIQUE(type,version),
  UNIQUE(type,published_at)
);
CREATE TABLE legal_document_translations (
  document_id uuid NOT NULL REFERENCES legal_documents(id),
  locale text NOT NULL CHECK (locale IN ('en','hi','kn','ta','te')),
  title varchar(200) NOT NULL CHECK (length(btrim(title))>0),
  body jsonb NOT NULL CHECK (jsonb_typeof(body)='array' AND jsonb_array_length(body)>0),
  PRIMARY KEY(document_id,locale)
);
CREATE TABLE legal_acceptances (
  user_id uuid NOT NULL REFERENCES users(id),
  document_id uuid NOT NULL REFERENCES legal_documents(id),
  device_id uuid NOT NULL,
  ip_hash char(64) NOT NULL,
  accepted_at timestamptz(3) NOT NULL DEFAULT now(),
  PRIMARY KEY(user_id,document_id)
);
CREATE INDEX legal_acceptances_document_id_idx ON legal_acceptances(document_id);

-- A published version and its translations are immutable evidence of what was accepted.
CREATE FUNCTION protect_published_legal_document() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP='DELETE' THEN
    IF OLD.published_at IS NOT NULL THEN RAISE EXCEPTION 'Published legal versions are immutable'; END IF;
    RETURN OLD;
  END IF;
  IF TG_OP='UPDATE' AND OLD.published_at IS NOT NULL AND NEW IS DISTINCT FROM OLD THEN
    RAISE EXCEPTION 'Published legal versions are immutable';
  END IF;
  IF NEW.published_at IS NOT NULL THEN
    -- All publication paths, including owner SQL, serialize against consent validation.
    PERFORM pg_advisory_xact_lock(hashtextextended('dilki:legal-publication',0));
    IF NOT EXISTS (SELECT 1 FROM legal_document_translations WHERE document_id=NEW.id AND locale='en') THEN
      RAISE EXCEPTION 'Publication requires an English translation';
    END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER protect_published_legal_document BEFORE INSERT OR UPDATE OR DELETE ON legal_documents
  FOR EACH ROW EXECUTE FUNCTION protect_published_legal_document();

CREATE FUNCTION protect_published_legal_translation() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE document uuid;
BEGIN
  document := OLD.document_id;
  IF EXISTS (SELECT 1 FROM legal_documents WHERE id=document AND published_at IS NOT NULL) THEN
    RAISE EXCEPTION 'Published legal translations are immutable';
  END IF;
  IF TG_OP='DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER protect_published_legal_translation BEFORE UPDATE OR DELETE ON legal_document_translations
  FOR EACH ROW EXECUTE FUNCTION protect_published_legal_translation();

REVOKE ALL ON legal_documents,legal_document_translations,legal_acceptances FROM dilki_app;
GRANT SELECT ON legal_documents,legal_document_translations TO dilki_app;
GRANT SELECT,INSERT ON legal_acceptances TO dilki_app;
