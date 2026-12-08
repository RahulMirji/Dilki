-- Additive preference only; no financial history or balances change.
ALTER TABLE host_profiles ADD COLUMN leaderboard_visible boolean NOT NULL DEFAULT true;
