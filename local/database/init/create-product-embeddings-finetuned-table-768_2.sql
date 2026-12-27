CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE IF NOT EXISTS products_embeddings_finetuned_768_2
(
    url             TEXT        NOT NULL,
    embedding       vector(768),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    last_updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (url)
);

CREATE INDEX ON products_embeddings_finetuned_768_2 USING hnsw (embedding vector_cosine_ops);

WITH input AS ( SELECT pil.url AS input_url, pil.product_title AS input_title, pil.product_price AS input_price, lower(regexp_replace(substring(pil.url FROM ?), ?, ?)) AS input_domain, pe_finetuned_768_2.embedding AS input_embedding_finetuned_768_2 FROM page_inferred_labels pil LEFT JOIN products_embeddings_finetuned_768_2 pe_finetuned_768_2 ON pe_finetuned_768_2.url = pil.url WHERE pil.url = $1 -- seed URL ), candidates AS ( SELECT pil.url A