CREATE SCHEMA IF NOT EXISTS staging;

CREATE TABLE IF NOT EXISTS staging.products (
    product_id INTEGER PRIMARY KEY CHECK (product_id > 0),
    title TEXT NOT NULL CHECK (length(trim(title)) > 0),
    category TEXT NOT NULL CHECK (length(trim(category)) > 0),
    brand TEXT,
    price NUMERIC(12, 2) NOT NULL CHECK (price >= 0),
    discount_pct NUMERIC(5, 2) NOT NULL CHECK (discount_pct BETWEEN 0 AND 100),
    discounted_price NUMERIC(12, 2) NOT NULL CHECK (discounted_price >= 0),
    rating NUMERIC(3, 2) NOT NULL CHECK (rating BETWEEN 0 AND 5),
    stock INTEGER NOT NULL CHECK (stock >= 0),
    source_updated_at TIMESTAMPTZ NOT NULL,
    loaded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

