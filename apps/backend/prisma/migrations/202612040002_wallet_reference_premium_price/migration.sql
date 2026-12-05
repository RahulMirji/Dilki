BEGIN;

-- Publish a new version so existing and pending orders keep their original snapshots.
LOCK TABLE wallet_pricing_versions, wallet_bundles IN SHARE ROW EXCLUSIVE MODE;
CREATE TEMP TABLE wallet_reference_price_source (
  pricing_version_id uuid PRIMARY KEY,
  pricing_version integer NOT NULL
) ON COMMIT DROP;
INSERT INTO wallet_reference_price_source
SELECT id, version FROM wallet_pricing_versions WHERE active;

DO $$
DECLARE
  source_id uuid;
BEGIN
  SELECT pricing_version_id INTO source_id FROM wallet_reference_price_source;
  IF source_id IS NULL THEN
    RAISE EXCEPTION 'WALLET_ACTIVE_PRICING_VERSION_REQUIRED';
  END IF;
  IF EXISTS (SELECT 1 FROM wallet_pricing_versions WHERE id='00000000-0000-4000-8000-000000000302') THEN
    RAISE EXCEPTION 'WALLET_REFERENCE_PRICING_VERSION_ALREADY_EXISTS';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM wallet_bundles
    WHERE pricing_version_id=source_id AND code='premium' AND active
      AND amount_paise=800000 AND credited_subunits=800000
  ) THEN
    RAISE EXCEPTION 'WALLET_PREMIUM_BUNDLE_CHANGED';
  END IF;
END $$;

INSERT INTO wallet_pricing_versions(
  id,version,subunits_per_diamond,voice_subunits_per_minute,video_subunits_per_minute,
  voice_host_paise_per_minute,video_host_paise_per_minute,message_subunits,
  message_host_paise,free_messages,introductions,active
)
SELECT
  '00000000-0000-4000-8000-000000000302',
  (SELECT COALESCE(MAX(version),0)+1 FROM wallet_pricing_versions),
  p.subunits_per_diamond,p.voice_subunits_per_minute,p.video_subunits_per_minute,
  p.voice_host_paise_per_minute,p.video_host_paise_per_minute,p.message_subunits,
  p.message_host_paise,p.free_messages,p.introductions,false
FROM wallet_pricing_versions p
JOIN wallet_reference_price_source source ON source.pricing_version_id=p.id;

INSERT INTO wallet_bundles(
  pricing_version_id,code,name,amount_paise,credited_subunits,currency,sort_order,active
)
SELECT
  '00000000-0000-4000-8000-000000000302',b.code,b.name,
  CASE WHEN b.code='premium' THEN 799900 ELSE b.amount_paise END,
  b.credited_subunits,b.currency,b.sort_order,b.active
FROM wallet_bundles b
JOIN wallet_reference_price_source source ON source.pricing_version_id=b.pricing_version_id
ORDER BY b.sort_order,b.code;

UPDATE wallet_pricing_versions p
SET active=false
FROM wallet_reference_price_source source
WHERE p.id=source.pricing_version_id;
UPDATE wallet_pricing_versions
SET active=true
WHERE id='00000000-0000-4000-8000-000000000302';

INSERT INTO commercial_audit_events(actor_id,action,target_id,reason,payload)
SELECT NULL,'PRICING_PUBLISHED','00000000-0000-4000-8000-000000000302',
  'Development wallet reference alignment; provisional pending client review.',
  jsonb_build_object(
    'previous_version',source.pricing_version_id,
    'premium_old_amount_paise',800000,
    'premium_new_amount_paise',799900,
    'premium_credited_subunits',800000
  )
FROM wallet_reference_price_source source;

COMMIT;
