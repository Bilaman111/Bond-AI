-- Create error_logs table for crash reporting and error tracking
-- Run this in your Supabase SQL editor

CREATE TABLE IF NOT EXISTS error_logs (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    type TEXT NOT NULL CHECK (type IN ('error', 'crash')),
    message TEXT,
    info JSONB,
    context JSONB,
    app_version TEXT NOT NULL,
    os_version TEXT,
    device_model TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for faster queries
CREATE INDEX IF NOT EXISTS idx_error_logs_type ON error_logs(type);
CREATE INDEX IF NOT EXISTS idx_error_logs_created_at ON error_logs(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_error_logs_app_version ON error_logs(app_version);

-- Enable Row Level Security
ALTER TABLE error_logs ENABLE ROW LEVEL SECURITY;

-- Policy: Anyone can insert error logs (no auth required)
CREATE POLICY "Anyone can log errors" ON error_logs
    FOR INSERT
    WITH CHECK (true);

-- Policy: Only service role can read error logs (for admin dashboard)
CREATE POLICY "Service role can read error logs" ON error_logs
    FOR SELECT
    USING (auth.role() = 'service_role');

-- Add comment for documentation
COMMENT ON TABLE error_logs IS 'Error and crash logs from Bond app';
