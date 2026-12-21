CREATE MATERIALIZED VIEW IF NOT EXISTS analytics.crawler_domain_error_rates AS
WITH failed AS (
    SELECT domain, COUNT(*) AS failed_count
    FROM analytics.failed_crawler_events
    WHERE event_ts > NOW() - INTERVAL '1 days'
      AND source = 'ecs_crawler'
    GROUP BY domain
),
     succeeded AS (
         SELECT domain, COUNT(*) AS success_count
         FROM analytics.success_crawler_events
         WHERE event_ts > NOW() - INTERVAL '1 days'
           AND source = 'ecs_crawler'
         GROUP BY domain
     ),
     rates AS (
         SELECT
             COALESCE(f.domain, s.domain) AS domain,
             COALESCE(f.failed_count, 0) AS failed_count,
             COALESCE(s.success_count, 0) AS success_count,
             ROUND(
                     100.0 * COALESCE(f.failed_count, 0)
                         / NULLIF(COALESCE(f.failed_count, 0) + COALESCE(s.success_count, 0), 0),
                     2
             ) AS error_percent
         FROM failed f
                  FULL OUTER JOIN succeeded s ON f.domain = s.domain
     )
SELECT *
FROM rates
WHERE error_percent > 25
  AND failed_count > 10
ORDER BY error_percent DESC;

SELECT cron.unschedule(jobid)
FROM cron.job
WHERE jobname = 'refresh_crawler_domain_error_rates';

SELECT cron.schedule(
               'refresh_crawler_domain_error_rates',
               '0 * * * *',
               'REFRESH MATERIALIZED VIEW analytics.crawler_domain_error_rates'
       );
