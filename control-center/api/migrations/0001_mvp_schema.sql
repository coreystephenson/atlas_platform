CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE resources (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    resource_code varchar(32) NOT NULL UNIQUE,
    resource_type varchar(32) NOT NULL,
    name varchar(253) NOT NULL,
    lifecycle_state varchar(32) NOT NULL DEFAULT 'active',
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE managed_nodes (
    resource_id uuid PRIMARY KEY REFERENCES resources(id) ON DELETE CASCADE,
    hostname varchar(253) NOT NULL,
    fqdn varchar(253),
    primary_ip inet,
    profile varchar(32) NOT NULL DEFAULT 'unknown',
    os_name varchar(128),
    os_version varchar(64),
    kernel_version varchar(128),
    architecture varchar(64),
    virtualization_type varchar(64),
    docker_version varchar(64),
    compose_version varchar(64),
    agent_version varchar(64) NOT NULL,
    status varchar(32) NOT NULL DEFAULT 'unknown',
    last_seen_at timestamptz
);

CREATE TABLE agent_credentials (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    node_id uuid NOT NULL REFERENCES managed_nodes(resource_id) ON DELETE CASCADE,
    token_hash text NOT NULL,
    issued_at timestamptz NOT NULL DEFAULT now(),
    expires_at timestamptz,
    revoked_at timestamptz,
    last_used_at timestamptz
);

CREATE TABLE heartbeats (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    node_id uuid NOT NULL REFERENCES managed_nodes(resource_id) ON DELETE CASCADE,
    recorded_at timestamptz NOT NULL,
    cpu_percent numeric(5,2) NOT NULL,
    memory_used_bytes bigint NOT NULL,
    memory_total_bytes bigint NOT NULL,
    disk_used_bytes bigint NOT NULL,
    disk_total_bytes bigint NOT NULL,
    uptime_seconds bigint NOT NULL
);

CREATE INDEX heartbeats_node_recorded_idx
    ON heartbeats(node_id, recorded_at DESC);

CREATE TABLE software_installations (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    node_id uuid NOT NULL REFERENCES managed_nodes(resource_id) ON DELETE CASCADE,
    name varchar(255) NOT NULL,
    publisher varchar(255),
    installed_version varchar(255) NOT NULL,
    source varchar(64) NOT NULL,
    architecture varchar(64),
    discovered_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX software_installations_identity_idx
    ON software_installations(node_id, name, source, COALESCE(architecture, ''));

CREATE TABLE container_instances (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    node_id uuid NOT NULL REFERENCES managed_nodes(resource_id) ON DELETE CASCADE,
    docker_id varchar(128) NOT NULL,
    name varchar(255) NOT NULL,
    image varchar(512) NOT NULL,
    image_digest varchar(512),
    state varchar(64) NOT NULL,
    health varchar(64),
    restart_count integer NOT NULL DEFAULT 0,
    ports_json jsonb NOT NULL DEFAULT '[]'::jsonb,
    discovered_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE(node_id, docker_id)
);

CREATE TABLE audit_events (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    actor_type varchar(32) NOT NULL,
    actor_id varchar(255) NOT NULL,
    action varchar(128) NOT NULL,
    resource_id uuid REFERENCES resources(id) ON DELETE SET NULL,
    result varchar(32) NOT NULL,
    source_ip inet,
    details_json jsonb NOT NULL DEFAULT '{}'::jsonb,
    recorded_at timestamptz NOT NULL DEFAULT now()
);
