// Supabase Edge Function for Bond App Feedback
// Deploy with: supabase functions deploy feedback

import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

const BOND_API_KEY = Deno.env.get('BOND_API_KEY')

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type, x-bond-api-key',
}

// Validate API key from request
function validateApiKey(req: Request): boolean {
  const apiKey = req.headers.get('x-bond-api-key')
  if (!BOND_API_KEY) return true
  return apiKey === BOND_API_KEY
}

interface FeedbackRequest {
  topic: string
  message: string
  email?: string
  appVersion?: string
  deviceInfo?: string
}

serve(async (req) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    // Validate API key
    if (!validateApiKey(req)) {
      return new Response(
        JSON.stringify({ error: 'Unauthorized' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Parse request body
    const { topic, message, email, appVersion, deviceInfo }: FeedbackRequest = await req.json()

    // Validate required fields
    if (!topic || !message) {
      return new Response(
        JSON.stringify({ error: 'Topic and message are required' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    if (message.length < 10) {
      return new Response(
        JSON.stringify({ error: 'Message must be at least 10 characters' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Initialize Supabase client
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    const supabase = createClient(supabaseUrl, supabaseKey)

    // Insert feedback into database
    const { data, error } = await supabase
      .from('feedback')
      .insert({
        topic,
        message,
        email: email || null,
        app_version: appVersion || null,
        device_info: deviceInfo || null,
        created_at: new Date().toISOString(),
        status: 'new'
      })
      .select()
      .single()

    if (error) {
      console.error('Database error:', error)
      return new Response(
        JSON.stringify({ error: 'Failed to save feedback' }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Return success response
    return new Response(
      JSON.stringify({
        success: true,
        message: 'Feedback received successfully',
        id: data.id
      }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    console.error('Error processing feedback:', error)
    return new Response(
      JSON.stringify({ error: 'Internal server error' }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})
