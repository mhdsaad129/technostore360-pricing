-- TechnoStore360 Multi-Region Competitive Price Intelligence Schema (PostgreSQL / Supabase)

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

CREATE TABLE regions (
    id                  SERIAL PRIMARY KEY,
    code                VARCHAR(10) UNIQUE NOT NULL,
    name                VARCHAR(100) NOT NULL,
    currency_code       VARCHAR(3) NOT NULL,
    currency_symbol     VARCHAR(10) NOT NULL,
    locale              VARCHAR(20) NOT NULL,
    tax_name            VARCHAR(50) DEFAULT 'VAT',
    default_tax_rate    NUMERIC(6, 4) DEFAULT 0.0000,
    prices_include_tax  BOOLEAN DEFAULT FALSE,
    is_active           BOOLEAN DEFAULT TRUE,
    created_at          TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE fx_rates (
    id                  BIGSERIAL PRIMARY KEY,
    base_currency       VARCHAR(3) NOT NULL DEFAULT 'USD',
    target_currency     VARCHAR(3) NOT NULL,
    rate                NUMERIC(18, 8) NOT NULL,
    source              VARCHAR(50) DEFAULT 'openexchangerates',
    fetched_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_fx_rates_target_fetched ON fx_rates (target_currency, fetched_at DESC);

CREATE TABLE products (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    sku                 VARCHAR(100) UNIQUE NOT NULL,
    vendor              VARCHAR(100) NOT NULL,
    name                VARCHAR(200) NOT NULL,
    plan_tier           VARCHAR(100) NOT NULL,
    category            VARCHAR(100) NOT NULL,
    billing_unit        VARCHAR(50) DEFAULT 'per_user_month',
    is_active           BOOLEAN DEFAULT TRUE,
    created_at          TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE regional_catalog (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id          UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    region_id           INT NOT NULL REFERENCES regions(id) ON DELETE CASCADE,
    technostore_url     TEXT NOT NULL,
    wholesale_cost_local NUMERIC(14, 4) NOT NULL,
    current_list_price_local NUMERIC(14, 4),
    last_synced_at      TIMESTAMPTZ,
    UNIQUE (product_id, region_id)
);

CREATE TABLE price_sources (
    id                  SERIAL PRIMARY KEY,
    name                VARCHAR(120) NOT NULL,
    source_type         VARCHAR(30) NOT NULL CHECK (source_type IN ('technostore', 'official_vendor', 'competitor')),
    base_url            TEXT NOT NULL,
    is_active           BOOLEAN DEFAULT TRUE
);

CREATE TABLE source_product_urls (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id          UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    region_id           INT NOT NULL REFERENCES regions(id) ON DELETE CASCADE,
    source_id           INT NOT NULL REFERENCES price_sources(id) ON DELETE CASCADE,
    target_url          TEXT NOT NULL,
    raw_billing_cycle   VARCHAR(30) DEFAULT 'monthly',
    raw_includes_tax    BOOLEAN DEFAULT FALSE,
    UNIQUE (product_id, region_id, source_id)
);

CREATE TABLE regional_price_history (
    id                  BIGSERIAL PRIMARY KEY,
    product_id          UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    region_id           INT NOT NULL REFERENCES regions(id) ON DELETE CASCADE,
    source_id           INT NOT NULL REFERENCES price_sources(id) ON DELETE CASCADE,
    raw_price           NUMERIC(14, 4) NOT NULL,
    raw_currency        VARCHAR(3) NOT NULL,
    raw_billing_cycle   VARCHAR(30) NOT NULL,
    raw_includes_tax    BOOLEAN NOT NULL,
    normalized_local_price NUMERIC(14, 4) NOT NULL,
    normalized_usd_price   NUMERIC(14, 4) NOT NULL,
    fx_rate_used        NUMERIC(18, 8) NOT NULL,
    scraped_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    scrape_status       VARCHAR(30) DEFAULT 'success',
    error_message       TEXT
);
CREATE INDEX idx_price_history_lookup ON regional_price_history (product_id, region_id, scraped_at DESC);

CREATE TABLE regional_pricing_rules (
    id                  SERIAL PRIMARY KEY,
    region_id           INT NOT NULL REFERENCES regions(id) ON DELETE CASCADE,
    product_id          UUID REFERENCES products(id) ON DELETE CASCADE,
    strategy            VARCHAR(50) NOT NULL DEFAULT 'undercut_lowest',
    undercut_pct        NUMERIC(5, 4) NOT NULL DEFAULT 0.0300,
    min_margin_pct      NUMERIC(5, 4) NOT NULL DEFAULT 0.1500,
    competitive_band_pct NUMERIC(5, 4) NOT NULL DEFAULT 0.0300,
    updated_at          TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE (region_id, product_id)
);

CREATE TABLE price_recommendations (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id          UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    region_id           INT NOT NULL REFERENCES regions(id) ON DELETE CASCADE,
    technostore_price_local NUMERIC(14, 4) NOT NULL,
    lowest_competitor_local NUMERIC(14, 4),
    market_avg_local    NUMERIC(14, 4),
    suggested_best_price_local NUMERIC(14, 4) NOT NULL,
    suggested_best_price_usd   NUMERIC(14, 4) NOT NULL,
    price_gap_pct       NUMERIC(7, 4),
    status              VARCHAR(20) NOT NULL CHECK (status IN ('Overpriced', 'Competitive', 'Underpriced')),
    margin_at_suggested NUMERIC(6, 4),
    rationale           TEXT,
    calculated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_recommendations_region ON price_recommendations (region_id, calculated_at DESC);

CREATE TABLE price_alerts (
    id                  BIGSERIAL PRIMARY KEY,
    product_id          UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    region_id           INT NOT NULL REFERENCES regions(id) ON DELETE CASCADE,
    source_id           INT REFERENCES price_sources(id),
    alert_type          VARCHAR(50) NOT NULL,
    message             TEXT NOT NULL,
    is_resolved         BOOLEAN DEFAULT FALSE,
    created_at          TIMESTAMPTZ DEFAULT NOW()
);
