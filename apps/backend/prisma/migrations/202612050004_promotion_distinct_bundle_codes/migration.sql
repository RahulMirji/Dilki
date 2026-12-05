BEGIN;
-- Older pricing versions retain active bundle rows for financial history. Deduplicate
-- their repeated codes through a new immutable campaign version, never by editing
-- terms referenced by an existing award or checkout.
WITH prior AS (
  UPDATE wallet_promotion_campaigns c SET active=false
  WHERE active AND cardinality(bundle_codes) > (
    SELECT count(DISTINCT code) FROM unnest(c.bundle_codes) code
  ) RETURNING *
)
INSERT INTO wallet_promotion_campaigns(
  campaign_key,version,realm,kind,percent,segments,min_paise,max_discount_paise,
  daily_budget_paise,ttl_hours,bundle_codes,starts_at,ends_at,paused
)
SELECT campaign_key,version+1,realm,kind,percent,segments,min_paise,max_discount_paise,
  daily_budget_paise,ttl_hours,ARRAY(SELECT DISTINCT code FROM unnest(prior.bundle_codes) code ORDER BY code),
  starts_at,ends_at,paused FROM prior;
COMMIT;
