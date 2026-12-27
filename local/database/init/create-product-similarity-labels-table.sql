CREATE TABLE IF NOT EXISTS product_similarity_labels
(
    url1       TEXT             NOT NULL,
    url2       TEXT             NOT NULL,
    similarity DOUBLE PRECISION NOT NULL CHECK (similarity >= 0 AND similarity <= 1),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (url1, url2)
);

DROP table product_similarity_labels

WITH input AS (
    SELECT
        pil.url AS input_url,
        pil.product_title AS input_title,
        pil.product_price AS input_price,
        LOWER(
                REGEXP_REPLACE(
                        SUBSTRING(
                                pil.url FROM '^(?:.*?://)?(?:[^@]+@)?([^:/?#]+)'
                        ),
                        '^www\.',
                        ''
                )
        ) AS input_domain,
        pe.embedding AS input_embedding_finetuned_768_2
    FROM page_inferred_labels AS pil
             LEFT JOIN products_embeddings_finetuned_768_2 AS pe
                       ON pe.url = pil.url
    WHERE pil.url = 'https://xmobile.lk/product/oneplus-buds-4/'
),
     candidates AS (
         SELECT
             pil.url AS candidate_url,
             pil.product_title AS candidate_title,
             pil.product_price AS candidate_price,
             pil.product_image_url AS candidate_image_url,
             pil.in_stock AS candidate_in_stock,
             LOWER(
                     REGEXP_REPLACE(
                             SUBSTRING(
                                     pil.url FROM '^(?:.*?://)?(?:[^@]+@)?([^:/?#]+)'
                             ),
                             '^www\.',
                             ''
                     )
             ) AS candidate_domain,
             pe.embedding AS candidate_embedding_finetuned_768_2
         FROM page_inferred_labels AS pil
                  LEFT JOIN products_embeddings_finetuned_768_2 AS pe
                            ON pe.url = pil.url
                  CROSS JOIN input AS i
         WHERE pil.url <> i.input_url
           AND pil.product_title IS NOT NULL
           AND pil.product_price IS NOT NULL
           AND LOWER(
                       REGEXP_REPLACE(
                               SUBSTRING(
                                       pil.url FROM '^(?:.*?://)?(?:[^@]+@)?([^:/?#]+)'
                               ),
                               '^www\.',
                               ''
                       )
               ) <> i.input_domain
     ),
     scored AS (
         SELECT
             i.input_url,
             i.input_domain,
             i.input_title,
             i.input_price,
             c.candidate_url,
             c.candidate_domain,
             c.candidate_title,
             c.candidate_price,
             c.candidate_image_url,
             c.candidate_in_stock,
             COALESCE(
                     SIMILARITY(LOWER(i.input_title), LOWER(c.candidate_title)),
                     0
             ) AS title_similarity,
             COALESCE(
                     1 - (
                         c.candidate_embedding_finetuned_768_2
                             <=> i.input_embedding_finetuned_768_2
                         ),
                     0
             ) AS cosine_similarity_finetuned_768
         FROM candidates AS c
                  CROSS JOIN input AS i
     )
SELECT
    candidate_url,
    candidate_title,
    candidate_price,
    candidate_image_url,
    candidate_in_stock,
    title_similarity,
    cosine_similarity_finetuned_768,
    (
        0.5 * title_similarity
            + 0.5 * cosine_similarity_finetuned_768
        ) AS combined_score
FROM scored
WHERE title_similarity >= 0.3
  AND cosine_similarity_finetuned_768 >= 0.7
ORDER BY
    cosine_similarity_finetuned_768 DESC,
    combined_score DESC
LIMIT 100;