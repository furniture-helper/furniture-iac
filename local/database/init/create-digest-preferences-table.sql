CREATE TABLE IF NOT EXISTS public.digest_preferences
(
    user_id    UUID        NOT NULL PRIMARY KEY REFERENCES auth.users (user_id),
    preference TEXT        NOT NULL
        CONSTRAINT digest_preferences_preference_check
            CHECK (preference = ANY (ARRAY ['daily'::TEXT, 'weekly'::TEXT, 'monthly'::TEXT, 'none'::TEXT])),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);
