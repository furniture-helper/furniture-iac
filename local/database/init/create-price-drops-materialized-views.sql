CREATE MATERIALIZED VIEW IF NOT EXISTS analytics.top_product_price_drops_relative AS
WITH latest_product_inferences AS
         (SELECT inferred.url,
                 page.domain,
                 inferred.product_title,
                 inferred.product_price AS current_price,
                 inferred.last_inferred_at
          FROM public.page_inferred_labels AS inferred
                   INNER JOIN public.pages AS page
                              ON page.url = inferred.url
                   INNER JOIN public.page_classifications AS classification
                              ON classification.url = inferred.url
          WHERE page.is_active IS TRUE
            AND classification.type = 'product'
            AND inferred.last_inferred_at >= NOW() - INTERVAL '1 days'
            AND inferred.last_inferred_at < NOW()
            AND inferred.in_stock IS TRUE
            AND inferred.product_price IS NOT NULL),
     price_comparisons AS
         (SELECT inference.url,
                 inference.domain,
                 inference.product_title,
                 inference.current_price,
                 inference.last_inferred_at,
                 baseline.price       AS previous_price,
                 baseline.recorded_at AS previous_price_recorded_at
          FROM latest_product_inferences AS inference
                   CROSS JOIN LATERAL
              (
              SELECT history.price,
                     history.recorded_at
              FROM public.product_price_history AS history
              WHERE history.url = inference.url
                AND history.recorded_at <= inference.last_inferred_at - INTERVAL '7 days'
                AND history.price IS NOT NULL
              ORDER BY history.recorded_at DESC
              LIMIT 1
              ) AS baseline),
     eligible_price_drops AS
         (SELECT url,
                 domain,
                 product_title,
                 current_price,
                 previous_price,
                 previous_price - current_price                                               AS price_drop_amount,
                 ROUND((previous_price - current_price) / NULLIF(previous_price, 0) * 100, 2) AS price_drop_percent,
                 last_inferred_at,
                 previous_price_recorded_at
          FROM price_comparisons
          WHERE previous_price >= 1000
            AND current_price >= 1000
            AND current_price >= previous_price * 0.5
            AND current_price < previous_price),
     ranked_price_drops AS
         (SELECT eligible_price_drops.*,
                 ROW_NUMBER() OVER (PARTITION BY domain ORDER BY price_drop_percent DESC, url) AS domain_rank
          FROM eligible_price_drops)
SELECT url,
       product_title,
       current_price,
       previous_price,
       price_drop_amount,
       price_drop_percent,
       last_inferred_at,
       previous_price_recorded_at
FROM ranked_price_drops
WHERE domain_rank <= 2
ORDER BY price_drop_percent DESC, url
LIMIT 25;

CREATE MATERIALIZED VIEW IF NOT EXISTS analytics.top_product_price_drops_absolute AS
WITH latest_product_inferences AS
         (SELECT inferred.url,
                 page.domain,
                 inferred.product_title,
                 inferred.product_price AS current_price,
                 inferred.last_inferred_at
          FROM public.page_inferred_labels AS inferred
                   INNER JOIN public.pages AS page
                              ON page.url = inferred.url
                   INNER JOIN public.page_classifications AS classification
                              ON classification.url = inferred.url
          WHERE page.is_active IS TRUE
            AND classification.type = 'product'
            AND inferred.last_inferred_at >= NOW() - INTERVAL '1 days'
            AND inferred.last_inferred_at < NOW()
            AND inferred.product_price IS NOT NULL
            AND inferred.in_stock IS TRUE),
     price_comparisons AS
         (SELECT inference.url,
                 inference.domain,
                 inference.product_title,
                 inference.current_price,
                 inference.last_inferred_at,
                 baseline.price       AS previous_price,
                 baseline.recorded_at AS previous_price_recorded_at
          FROM latest_product_inferences AS inference
                   CROSS JOIN LATERAL
              (
              SELECT history.price,
                     history.recorded_at
              FROM public.product_price_history AS history
              WHERE history.url = inference.url
                AND history.recorded_at <= inference.last_inferred_at - INTERVAL '7 days'
                AND history.price IS NOT NULL
              ORDER BY history.recorded_at DESC
              LIMIT 1
              ) AS baseline),
     eligible_price_drops AS
         (SELECT url,
                 domain,
                 product_title,
                 current_price,
                 previous_price,
                 previous_price - current_price                                               AS price_drop_amount,
                 ROUND((previous_price - current_price) / NULLIF(previous_price, 0) * 100, 2) AS price_drop_percent,
                 last_inferred_at,
                 previous_price_recorded_at
          FROM price_comparisons
          WHERE previous_price >= 1000
            AND current_price >= 1000
            AND current_price >= previous_price * 0.5
            AND current_price < previous_price),
     ranked_price_drops AS
         (SELECT eligible_price_drops.*,
                 ROW_NUMBER() OVER (PARTITION BY domain ORDER BY price_drop_amount DESC, url) AS domain_rank
          FROM eligible_price_drops)
SELECT url,
       product_title,
       current_price,
       previous_price,
       price_drop_amount,
       price_drop_percent,
       last_inferred_at,
       previous_price_recorded_at
FROM ranked_price_drops
WHERE domain_rank <= 2
ORDER BY price_drop_amount DESC, url
LIMIT 25;

SELECT cron.unschedule(jobid)
FROM cron.job
WHERE jobname = 'refresh_top_10_product_price_drops_relative';

SELECT cron.unschedule(jobid)
FROM cron.job
WHERE jobname = 'refresh_top_10_product_price_drops_absolute';

SELECT cron.schedule(
               'refresh_top_10_product_price_drops_relative',
               '0 21 * * *',
               'REFRESH MATERIALIZED VIEW analytics.top_product_price_drops_relative'
       );

SELECT cron.schedule(
               'refresh_top_10_product_price_drops_absolute',
               '0 21 * * *',
               'REFRESH MATERIALIZED VIEW analytics.top_product_price_drops_absolute'
       );


DROP materialized view analytics.top_product_price_drops_relative

SELECT jobid, schedule, command, database, username, active
FROM cron.job
ORDER BY jobid;

GRANT SELECT ON analytics.top_product_price_drops_relative TO search_api_user;
GRANT SELECT ON analytics.top_product_price_drops_absolute TO search_api_user;

SELECT d.start_time, d.end_time, d.status, d.return_message
FROM cron.job AS j
         JOIN cron.job_run_details AS d USING (jobid)
WHERE j.jobname = 'refresh_top_10_product_price_drops_relative'
ORDER BY d.start_time DESC
LIMIT 1;

REFRESH MATERIALIZED VIEW analytics.top_product_price_drops_relative
REFRESH MATERIALIZED VIEW analytics.top_product_price_drops_absolute

