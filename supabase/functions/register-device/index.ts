// Supabase Edge Function for Device Token Registration
// Deploy with: supabase functions deploy register-device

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

interface DeviceRegistrationRequest {
  deviceToken: string
  platform: 'ios' | 'android'
  appVersion?: string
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
    const { deviceToken, platform, appVersion }: DeviceRegistrationRequest = await req.json()

    // Validate required fields
    if (!deviceToken || !platform) {
      return new Response(
        JSON.stringify({ error: 'Device token and platform are required' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Initialize Supabase client
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    const supabase = createClient(supabaseUrl, supabaseKey)

    // Upsert device token (update if exists, insert if new)
    const { data, error } = await supabase
      .from('device_tokens')
      .upsert(
        {
          token: deviceToken,
          platform,
          app_version: appVersion || null,
          last_seen_at: new Date().toISOString(),
          is_active: true
        },
        {
          onConflict: 'token',
          ignoreDuplicates: false
        }
      )
      .select()
      .single()

    if (error) {
      console.error('Database error:', error)
      return new Response(
        JSON.stringify({ error: 'Failed to register device' }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    // Return success response
    return new Response(
      JSON.stringify({
        success: true,
        message: 'Device registered successfully'
      }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    console.error('Error registering device:', error)
    return new Response(
      JSON.stringify({ error: 'Internal server error' }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})
