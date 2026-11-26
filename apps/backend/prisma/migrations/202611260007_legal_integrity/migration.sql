-- Forward-only integrity repair. Keep prior migrations and all consent evidence intact.
-- Lock before row locks, using the same key as acceptance and gender confirmation.
CREATE FUNCTION serialize_legal_publication() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('dilki:legal-publication',0));
  RETURN NULL;
END $$;
CREATE TRIGGER serialize_legal_documents BEFORE INSERT OR UPDATE OR DELETE ON legal_documents
  FOR EACH STATEMENT EXECUTE FUNCTION serialize_legal_publication();
CREATE TRIGGER serialize_legal_translations BEFORE INSERT OR UPDATE OR DELETE ON legal_document_translations
  FOR EACH STATEMENT EXECUTE FUNCTION serialize_legal_publication();

CREATE FUNCTION legal_blocks_valid(body jsonb) RETURNS boolean LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE
  block jsonb;
  item jsonb;
  -- ECMAScript String.trim whitespace, matching the API's block validator.
  whitespace constant text := U&'\0009\000A\000B\000C\000D\0020\00A0\1680\2000\2001\2002\2003\2004\2005\2006\2007\2008\2009\200A\2028\2029\202F\205F\3000\FEFF';
BEGIN
  IF body IS NULL OR jsonb_typeof(body)<>'array' THEN RETURN false; END IF;
  IF jsonb_array_length(body)=0 THEN RETURN false; END IF;
  FOR block IN SELECT value FROM jsonb_array_elements(body) LOOP
    IF jsonb_typeof(block)<>'object' THEN RETURN false; END IF;
    IF (SELECT count(*) FROM jsonb_object_keys(block))<>2 THEN RETURN false; END IF;
    IF block->>'type' IN ('heading','paragraph') THEN
      IF jsonb_typeof(block->'text') IS DISTINCT FROM 'string' THEN RETURN false; END IF;
      IF btrim(block->>'text',whitespace)='' THEN RETURN false; END IF;
    ELSIF block->>'type'='list' THEN
      IF jsonb_typeof(block->'items') IS DISTINCT FROM 'array' THEN RETURN false; END IF;
      IF jsonb_array_length(block->'items')=0 THEN RETURN false; END IF;
      FOR item IN SELECT value FROM jsonb_array_elements(block->'items') LOOP
        IF jsonb_typeof(item)<>'string' THEN RETURN false; END IF;
        IF btrim(item#>>'{}',whitespace)='' THEN RETURN false; END IF;
      END LOOP;
    ELSE RETURN false;
    END IF;
  END LOOP;
  RETURN true;
END $$;

CREATE OR REPLACE FUNCTION protect_published_legal_document() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP='DELETE' THEN
    IF OLD.published_at IS NOT NULL THEN RAISE EXCEPTION 'Published legal versions are immutable'; END IF;
    RETURN OLD;
  END IF;
  IF TG_OP='UPDATE' AND OLD.published_at IS NOT NULL AND NEW IS DISTINCT FROM OLD THEN
    RAISE EXCEPTION 'Published legal versions are immutable';
  END IF;
  IF NEW.published_at IS NOT NULL THEN
    IF NOT EXISTS (SELECT 1 FROM legal_document_translations WHERE document_id=NEW.id AND locale='en') THEN
      RAISE EXCEPTION 'Publication requires an English translation';
    END IF;
    IF EXISTS (SELECT 1 FROM legal_document_translations WHERE document_id=NEW.id AND NOT legal_blocks_valid(body)) THEN
      RAISE EXCEPTION 'Publication requires valid legal content blocks';
    END IF;
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION protect_published_legal_translation() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP<>'INSERT' THEN
    IF EXISTS (SELECT 1 FROM legal_documents WHERE id=OLD.document_id AND published_at IS NOT NULL) THEN
      RAISE EXCEPTION 'Published legal translations are immutable';
    END IF;
  END IF;
  IF TG_OP<>'DELETE' THEN
    IF EXISTS (SELECT 1 FROM legal_documents WHERE id=NEW.document_id AND published_at IS NOT NULL) THEN
      RAISE EXCEPTION 'Published legal translations are immutable';
    END IF;
    RETURN NEW;
  END IF;
  RETURN OLD;
END $$;
DROP TRIGGER protect_published_legal_translation ON legal_document_translations;
CREATE TRIGGER protect_published_legal_translation BEFORE INSERT OR UPDATE OR DELETE ON legal_document_translations
  FOR EACH ROW EXECUTE FUNCTION protect_published_legal_translation();
