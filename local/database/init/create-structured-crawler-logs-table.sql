CREATE TABLE IF NOT EXISTS structured_crawler_logs
(
    id           SERIAL PRIMARY KEY,
    domain       VARCHAR(100)             NOT NULL,
    num_products INTEGER                  NOT NULL,
    crawled_at   TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at   TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at   TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_structured_crawler_logs_crawled_at
    ON structured_crawler_logs (crawled_at);
