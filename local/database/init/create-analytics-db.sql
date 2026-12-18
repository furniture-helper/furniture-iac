CREATE SCHEMA IF NOT EXISTS analytics;

CREATE EXTENSION IF NOT EXISTS pg_partman SCHEMA analytics;
CREATE EXTENSION IF NOT EXISTS pg_cron;

CREATE TABLE analytics.success_crawler_events
(
    id       BIGSERIAL   NOT NULL,
    event_ts TIMESTAMPTZ NOT NULL,
    url      TEXT        NOT NULL,
    domain   TEXT        NOT NULL,
    host     TEXT        NOT NULL,
    region   TEXT        NOT NULL,
    duration INTERVAL    NOT NULL,
    PRIMARY KEY (id, event_ts)
) PARTITION BY RANGE (event_ts);

SELECT analytics.create_parent(
               p_parent_table => 'analytics.success_crawler_events',
               p_control => 'event_ts',
               p_interval => '1 day',
               p_premake => 3
       );

UPDATE analytics.part_config
SET retention            = '90 days',
    retention_keep_table = false
WHERE parent_table = 'analytics.success_crawler_events';

CREATE TABLE analytics.failed_crawler_events
(
    id            BIGSERIAL   NOT NULL,
    event_ts      TIMESTAMPTZ NOT NULL,
    url           TEXT        NOT NULL,
    domain        TEXT        NOT NULL,
    host          TEXT        NOT NULL,
    region        TEXT        NOT NULL,
    error_message TEXT        NOT NULL,
    PRIMARY KEY (id, event_ts)
) PARTITION BY RANGE (event_ts);

SELECT analytics.create_parent(
               p_parent_table => 'analytics.failed_crawler_events',
               p_control => 'event_ts',
               p_interval => '1 day',
               p_premake => 3
       );

UPDATE analytics.part_config
SET retention            = '90 days',
    retention_keep_table = false
WHERE parent_table = 'analytics.failed_crawler_events';

CREATE TABLE analytics.minimizer_events
(
    id             BIGSERIAL   NOT NULL,
    event_ts       TIMESTAMPTZ NOT NULL,
    url            TEXT        NOT NULL,
    domain         TEXT        NOT NULL,
    original_size  BIGINT      NOT NULL,
    minimized_size BIGINT      NOT NULL,
    PRIMARY KEY (id, event_ts)
) PARTITION BY RANGE (event_ts);

SELECT analytics.create_parent(
               p_parent_table => 'analytics.minimizer_events',
               p_control => 'event_ts',
               p_interval => '1 day',
               p_premake => 3
       );

UPDATE analytics.part_config
SET retention            = '90 days',
    retention_keep_table = false
WHERE parent_table = 'analytics.success_minimizer_events';

CREATE TABLE analytics.classification_event
(
    id             BIGSERIAL        NOT NULL,
    event_ts       TIMESTAMPTZ      NOT NULL,
    url            TEXT             NOT NULL,
    domain         TEXT             NOT NULL,
    classification TEXT             NOT NULL,
    confidence     DOUBLE PRECISION NOT NULL,
    PRIMARY KEY (id, event_ts)
) PARTITION BY RANGE (event_ts);

SELECT analytics.create_parent(
               p_parent_table => 'analytics.classification_event',
               p_control => 'event_ts',
               p_interval => '1 day',
               p_premake => 3
       );

UPDATE analytics.part_config
SET retention            = '90 days',
    retention_keep_table = false
WHERE parent_table = 'analytics.classification_event';

SELECT cron.schedule('@daily', $$SELECT analytics.run_maintenance_proc();$$);

ALTER TABLE analytics.classification_event
    ADD COLUMN source TEXT;

CREATE TABLE analytics.extraction_events
(
    id       BIGSERIAL   NOT NULL,
    event_ts TIMESTAMPTZ NOT NULL,
    url      TEXT        NOT NULL,
    domain   TEXT        NOT NULL,
    source   TEXT        NOT NULL,
    PRIMARY KEY (id, event_ts)
) PARTITION BY RANGE (event_ts);

DELETE
FROM analytics.part_config
WHERE parent_table = 'analytics.extraction_events';

SELECT analytics.create_parent(
               p_parent_table => 'analytics.extraction_events',
               p_control => 'event_ts',
               p_interval => '1 day',
               p_premake => 3
       );

UPDATE analytics.part_config
SET retention            = '90 days',
    retention_keep_table = false
WHERE parent_table = 'analytics.extraction_events';

ALTER TABLE analytics.success_crawler_events
    ADD COLUMN source TEXT;
ALTER TABLE analytics.failed_crawler_events
    ADD COLUMN source TEXT;