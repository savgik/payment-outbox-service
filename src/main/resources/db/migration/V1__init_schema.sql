CREATE TABLE payments(
    id UUID PRIMARY KEY DEFAULT uuidv7(),
    from_account_id VARCHAR(64) NOT NULL,
    to_account_id VARCHAR(64) NOT NULL,
    amount NUMERIC(19, 4) NOT NULL,
    currency VARCHAR(3) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    status VARCHAR(255) NOT NULL DEFAULT 'CREATED',
    version BIGINT NOT NULL DEFAULT 0,

    CONSTRAINT chk_positive_amount CHECK (amount > 0),
    CONSTRAINT chk_different_account CHECK (from_account_id <> to_account_id),
    CONSTRAINT chk_currency_length CHECK (currency ~ '^[A-Z]{3}$'),
    CONSTRAINT chk_payment_status CHECK(status IN ('CREATED', 'COMPLETED','FAILED','REJECTED'))
);

CREATE INDEX idx_payments_created_at on payments (created_at);

CREATE TABLE idempotency_keys(
    key VARCHAR(255) PRIMARY KEY,
    request_hash VARCHAR(64) NOT NULL,
    status VARCHAR(255) NOT NULL DEFAULT 'IN_PROGRESS',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    locked_until TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '30 seconds'),
    expires_at TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '24 hours'),
    response_status INT,
    response_body JSONB,

    CONSTRAINT chk_idempotency_status CHECK(status IN ('IN_PROGRESS','COMPLETED','FAILED')),
    CONSTRAINT chk_idempotency_key CHECK (char_length(trim(key)) > 0)
);

CREATE INDEX idx_idempotency_expires_at on idempotency_keys (expires_at);

CREATE TABLE outbox_events(
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    aggregate_type VARCHAR(64) NOT NULL,
    aggregate_id UUID NOT NULL,
    event_type VARCHAR(64) NOT NULL,
    payload JSONB NOT NULL,
    status VARCHAR(255) NOT NULL DEFAULT 'NEW',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    next_attempt_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    sent_at TIMESTAMPTZ,
    retry_count INT NOT NULL DEFAULT 0,
    last_error TEXT,

    CONSTRAINT chk_outbox_events_status CHECK(status IN ('NEW','SENT', 'DEAD'))
);

CREATE INDEX idx_outbox_events_new_status on outbox_events (next_attempt_at,created_at) WHERE status = 'NEW';