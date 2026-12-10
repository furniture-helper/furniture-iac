DO $$
BEGIN
    IF to_regclass('analytics.product_metadata_snapshot') IS NULL
       AND to_regclass('analytics.recent_inference_metrics') IS NOT NULL THEN
        ALTER MATERIALIZED VIEW analytics.recent_inference_metrics
            RENAME TO product_metadata_snapshot;
    END IF;
END;
$$;

CREATE MATERIALIZED VIEW IF NOT EXISTS analytics.product_metadata_snapshot AS
WITH recent_inferences AS
(
    SELECT url,
           NULLIF(
                   regexp_replace(
                           lower(
                                   regexp_replace(
                                           regexp_replace(
                                                   substring(url FROM '^[[:alpha:]][[:alnum:].+-]*://([^/?#]+)'),
                                                   '^.*@',
                                                   ''
                                           ),
                                           '(:[0-9]+)?$',
                                           ''
                                   )
                           ),
                           '\.$',
                           ''
                   ),
                   ''
           ) AS hostname
    FROM public.page_inferred_labels
    WHERE last_inferred_at >= NOW() - INTERVAL '14 days'
      AND last_inferred_at < NOW()
)
SELECT COUNT(DISTINCT url)::BIGINT AS "ProductCount",
       COALESCE(
               ARRAY_AGG(DISTINCT hostname ORDER BY hostname)
                       FILTER (WHERE hostname IS NOT NULL),
               ARRAY[]::TEXT[]
       ) AS "Domains"
FROM recent_inferences;

SELECT cron.unschedule(jobid)
FROM cron.job
WHERE jobname = 'refresh_recent_inference_metrics';

SELECT cron.schedule(
               'refresh_product_metadata_snapshot',
               '0 * * * *',
               'REFRESH MATERIALIZED VIEW analytics.product_metadata_snapshot'
       );

CREATE TABLE IF NOT EXISTS analytics.product_metadata_history
(
    "Timestamp"   DATE PRIMARY KEY,
    "ProductCount" BIGINT NOT NULL,
    "DomainCount"  BIGINT NOT NULL
);

INSERT INTO analytics.product_metadata_history ("Timestamp", "ProductCount", "DomainCount")
WITH recent_inferences AS
(
    SELECT url,
           NULLIF(
                   regexp_replace(
                           lower(
                                   regexp_replace(
                                           regexp_replace(
                                                   substring(url FROM '^[[:alpha:]][[:alnum:].+-]*://([^/?#]+)'),
                                                   '^.*@',
                                                   ''
                                           ),
                                           '(:[0-9]+)?$',
                                           ''
                                   )
                           ),
                           '\.$',
                           ''
                   ),
                   ''
           ) AS hostname
    FROM public.page_inferred_labels
    WHERE last_inferred_at >= NOW() - INTERVAL '14 days'
      AND last_inferred_at < NOW()
)
SELECT timezone('UTC', NOW())::DATE,
       COUNT(DISTINCT url)::BIGINT,
       COUNT(DISTINCT hostname)::BIGINT
FROM recent_inferences
ON CONFLICT ("Timestamp") DO UPDATE
SET "ProductCount" = EXCLUDED."ProductCount",
    "DomainCount" = EXCLUDED."DomainCount";

SELECT cron.schedule(
               'insert_product_metadata_history',
               '0 0 * * *',
               $history$
               INSERT INTO analytics.product_metadata_history ("Timestamp", "ProductCount", "DomainCount")
               WITH recent_inferences AS
               (
                   SELECT url,
                          NULLIF(
                                  regexp_replace(
                                          lower(
                                                  regexp_replace(
                                                          regexp_replace(
                                                                  substring(url FROM '^[[:alpha:]][[:alnum:].+-]*://([^/?#]+)'),
                                                                  '^.*@',
                                                                  ''
                                                          ),
                                                          '(:[0-9]+)?$',
                                                          ''
                                                  )
                                          ),
                                          '\.$',
                                          ''
                                  ),
                                  ''
                          ) AS hostname
                   FROM public.page_inferred_labels
                   WHERE last_inferred_at >= NOW() - INTERVAL '14 days'
                     AND last_inferred_at < NOW()
               )
               SELECT timezone('UTC', NOW())::DATE,
                      COUNT(DISTINCT url)::BIGINT,
                      COUNT(DISTINCT hostname)::BIGINT
               FROM recent_inferences
               ON CONFLICT ("Timestamp") DO UPDATE
               SET "ProductCount" = EXCLUDED."ProductCount",
                   "DomainCount" = EXCLUDED."DomainCount"
               $history$
       );
