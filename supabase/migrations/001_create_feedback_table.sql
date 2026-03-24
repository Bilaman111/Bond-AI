-- Create feedback table for Bond app
-- Run this in your Supabase SQL editor

CREATE TABLE IF NOT EXISTS feedback (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    topic TEXT NOT NULL,
    message TEXT NOT NULL,
    email TEXT,
    app_version TEXT,
    device_info TEXT,
    status TEXT DEFAULT 'new' CHECK (status IN ('new', 'read', 'resolved', 'archived')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create index for faster queries
CREATE INDEX IF NOT EXISTS idx_feedback_status ON feedback(status);
CREATE INDEX IF NOT EXISTS idx_feedback_created_at ON feedback(created_at DESC);

-- Enable Row Level Security
ALTER TABLE feedback ENABLE ROW LEVEL SECURITY;

-- Policy: Anyone can insert feedback (no auth required for feedback submission)
CREATE POLICY "Anyone can submit feedback" ON feedback
    FOR INSERT
    WITH CHECK (true);

-- Policy: Only service role can read feedback (for admin dashboard)
CREATE POLICY "Service role can read feedback" ON feedback
    FOR SELECT
    USING (auth.role() = 'service_role');

-- Policy: Only service role can update feedback
CREATE POLICY "Service role can update feedback" ON feedback
    FOR UPDATE
    USING (auth.role() = 'service_role');

-- Add comment for documentation
COMMENT ON TABLE feedback IS 'User feedback and support requests from Bond app';
