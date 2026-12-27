CREATE TABLE IF NOT EXISTS public.notifications_delivery_ledger
(
    idempotency_key   BYTEA       NOT NULL
        CONSTRAINT notifications_delivery_ledger_idempotency_key_length_check
            CHECK (octet_length(idempotency_key) = 32),
    user_id           UUID        NOT NULL REFERENCES auth.users (user_id),
    notification_type TEXT        NOT NULL,
    status            TEXT        NOT NULL DEFAULT 'scheduled'
        CONSTRAINT notifications_delivery_ledger_status_check
            CHECK (status IN ('scheduled', 'sent', 'failed')),
    created_at        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    scheduled_at      TIMESTAMPTZ NOT NULL,
    sent_at           TIMESTAMPTZ,
    PRIMARY KEY (idempotency_key)
);
