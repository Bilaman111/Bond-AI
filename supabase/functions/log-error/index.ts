// Supabase Edge Function for Error Logging
// Deploy with: supabase functions deploy log-error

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

interface ErrorLogRequest {
  type: 'error' | 'crash'
  message?: string
  info?: Record<string, string>
  context?: Record<string, any>
  appVersion: string
  osVersion: string
  deviceModel?: string
  timestamp: string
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
    const errorLog: ErrorLogRequest = await req.json()

    // Validate required fields
    if (!errorLog.type || !errorLog.appVersion) {
      return new Response(
        JSON.stringify({ error: 'Type and appVersion are required' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Initialize Supabase client
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    const supabase = createClient(supabaseUrl, supabaseKey)

    // Insert error log into database
    const { data, error } = await supabase
      .from('error_logs')
      .insert({
        type: errorLog.type,
        message: errorLog.message || null,
        info: errorLog.info || null,
        context: errorLog.context || null,
        app_version: errorLog.appVersion,
        os_version: errorLog.osVersion,
        device_model: errorLog.deviceModel || null,
        created_at: errorLog.timestamp || new Date().toISOString()
      })
      .select()
      .single()

    if (error) {
      console.error('Database error:', error)
      return new Response(
        JSON.stringify({ error: 'Failed to log error' }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Return success response
    return new Response(
      JSON.stringify({
        success: true,
        id: data.id
      }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    console.error('Error processing log:', error)
    return new Response(
      JSON.stringify({ error: 'Internal server error' }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})
