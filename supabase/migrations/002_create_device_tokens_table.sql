-- Create device_tokens table for push notifications
-- Run this in your Supabase SQL editor

CREATE TABLE IF NOT EXISTS device_tokens (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    token TEXT NOT NULL UNIQUE,
    platform TEXT NOT NULL CHECK (platform IN ('ios', 'android')),
    app_version TEXT,
    is_active BOOLEAN DEFAULT true,
    last_seen_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create index for faster queries
CREATE INDEX IF NOT EXISTS idx_device_tokens_active ON device_tokens(is_active) WHERE is_active = true;
CREATE INDEX IF NOT EXISTS idx_device_tokens_platform ON device_tokens(platform);

-- Enable Row Level Security
ALTER TABLE device_tokens ENABLE ROW LEVEL SECURITY;

-- Policy: Anyone can insert/update their device token (no auth required)
CREATE POLICY "Anyone can register device" ON device_tokens
    FOR INSERT
    WITH CHECK (true);

CREATE POLICY "Anyone can update device" ON device_tokens
    FOR UPDATE
    USING (true);

-- Policy: Only service role can read device tokens (for sending push notifications)
CREATE POLICY "Service role can read devices" ON device_tokens
    FOR SELECT
    USING (auth.role() = 'service_role');

-- Add comment for documentation
COMMENT ON TABLE device_tokens IS 'Device tokens for push notification delivery';
