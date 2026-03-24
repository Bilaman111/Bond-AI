-- Analytics Events Table
-- Stores all analytics events from the Bond iOS app
-- Privacy-focused: no PII, uses anonymous device IDs

CREATE TABLE IF NOT EXISTS analytics_events (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    device_id TEXT NOT NULL,
    event_name TEXT NOT NULL,
    event_category TEXT NOT NULL,
    event_properties JSONB DEFAULT '{}',
    app_version TEXT NOT NULL,
    os_version TEXT NOT NULL,
    device_model TEXT,
    timestamp TIMESTAMPTZ DEFAULT NOW(),
    session_id UUID,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create indexes for efficient querying
CREATE INDEX idx_analytics_events_device_id ON analytics_events(device_id);
CREATE INDEX idx_analytics_events_event_name ON analytics_events(event_name);
CREATE INDEX idx_analytics_events_event_category ON analytics_events(event_category);
CREATE INDEX idx_analytics_events_timestamp ON analytics_events(timestamp DESC);
CREATE INDEX idx_analytics_events_session_id ON analytics_events(session_id);

-- Composite index for funnel queries
CREATE INDEX idx_analytics_funnel ON analytics_events(device_id, event_name, timestamp);

-- Enable Row Level Security
ALTER TABLE analytics_events ENABLE ROW LEVEL SECURITY;

-- Policy: Allow inserts from authenticated and anon (Edge Function uses service role)
CREATE POLICY "Allow insert analytics" ON analytics_events
    FOR INSERT
    WITH CHECK (true);

-- Policy: Allow reads for service role (dashboard queries)
CREATE POLICY "Allow read analytics" ON analytics_events
    FOR SELECT
    USING (true);

-- Revenue Events Table (synced from RevenueCat webhooks)
CREATE TABLE IF NOT EXISTS revenue_events (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    device_id TEXT NOT NULL,
    event_type TEXT NOT NULL,  -- 'purchase', 'renewal', 'cancellation', 'expiration', etc.
    product_id TEXT NOT NULL,
    price DECIMAL(10, 2),
    currency TEXT DEFAULT 'USD',
    subscription_period TEXT,  -- 'monthly', 'yearly', 'lifetime'
    transaction_id TEXT,
    original_transaction_id TEXT,
    purchase_date TIMESTAMPTZ,
    expiration_date TIMESTAMPTZ,
    store TEXT DEFAULT 'app_store',
    environment TEXT DEFAULT 'PRODUCTION',
    cancellation_reason TEXT,
    event_properties JSONB DEFAULT '{}',
    timestamp TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_revenue_events_device_id ON revenue_events(device_id);
CREATE INDEX idx_revenue_events_event_type ON revenue_events(event_type);
CREATE INDEX idx_revenue_events_timestamp ON revenue_events(timestamp DESC);
CREATE INDEX idx_revenue_events_product_id ON revenue_events(product_id);

ALTER TABLE revenue_events ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow insert revenue" ON revenue_events
    FOR INSERT
    WITH CHECK (true);

CREATE POLICY "Allow read revenue" ON revenue_events
    FOR SELECT
    USING (true);

-- Daily Aggregates Table (for dashboard performance)
CREATE TABLE IF NOT EXISTS analytics_daily_aggregates (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    date DATE NOT NULL,
    metric_name TEXT NOT NULL,
    metric_value DECIMAL(15, 2) NOT NULL,
    dimensions JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(date, metric_name, dimensions)
);

CREATE INDEX idx_daily_aggregates_date ON analytics_daily_aggregates(date DESC);
CREATE INDEX idx_daily_aggregates_metric ON analytics_daily_aggregates(metric_name);

ALTER TABLE analytics_daily_aggregates ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow all aggregates" ON analytics_daily_aggregates
    FOR ALL
    USING (true);

-- SQL Views for Dashboard Metrics

-- Funnel conversion rates (last 30 days)
CREATE OR REPLACE VIEW funnel_metrics AS
SELECT
    COUNT(DISTINCT CASE WHEN event_name = 'app_install' THEN device_id END) as installs,
    COUNT(DISTINCT CASE WHEN event_name = 'onboarding_started' THEN device_id END) as onboarding_started,
    COUNT(DISTINCT CASE WHEN event_name = 'onboarding_first_person_created' THEN device_id END) as first_person,
    COUNT(DISTINCT CASE WHEN event_name = 'onboarding_first_memory_created' THEN device_id END) as first_memory,
    COUNT(DISTINCT CASE WHEN event_name = 'paywall_viewed' THEN device_id END) as paywall_views,
    COUNT(DISTINCT CASE WHEN event_name = 'purchase_completed' THEN device_id END) as purchases
FROM analytics_events
WHERE timestamp > NOW() - INTERVAL '30 days';

-- Revenue metrics
CREATE OR REPLACE VIEW revenue_metrics AS
SELECT
    COALESCE(SUM(price), 0) as total_revenue,
    COUNT(*) as total_purchases,
    COALESCE(SUM(price) / NULLIF(
        (SELECT COUNT(DISTINCT device_id) FROM analytics_events WHERE event_name = 'app_install'),
        0
    ), 0) as revenue_per_install,
    COALESCE(SUM(CASE WHEN subscription_period = 'monthly' THEN price ELSE 0 END), 0) as monthly_revenue,
    COALESCE(SUM(CASE WHEN subscription_period = 'yearly' THEN price ELSE 0 END), 0) as yearly_revenue,
    COALESCE(SUM(CASE WHEN subscription_period = 'lifetime' THEN price ELSE 0 END), 0) as lifetime_revenue
FROM revenue_events
WHERE event_type = 'purchase';

-- Daily feature usage
CREATE OR REPLACE VIEW daily_feature_usage AS
SELECT
    DATE(timestamp) as date,
    event_name,
    COUNT(*) as count,
    COUNT(DISTINCT device_id) as unique_users
FROM analytics_events
WHERE event_category IN ('features', 'suggestions')
GROUP BY DATE(timestamp), event_name
ORDER BY date DESC;

-- Add comments for documentation
COMMENT ON TABLE analytics_events IS 'User behavior analytics events from Bond iOS app';
COMMENT ON TABLE revenue_events IS 'Revenue and subscription events synced from RevenueCat';
COMMENT ON TABLE analytics_daily_aggregates IS 'Pre-computed daily metrics for dashboard performance';
