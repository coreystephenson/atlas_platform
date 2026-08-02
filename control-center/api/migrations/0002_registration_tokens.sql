CREATE SEQUENCE IF NOT EXISTS resource_code_sequence START 1;
CREATE TABLE IF NOT EXISTS registration_tokens (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), token_hash text NOT NULL UNIQUE,
 description text, expires_at timestamptz NOT NULL, consumed_at timestamptz,
 created_at timestamptz NOT NULL DEFAULT now());
