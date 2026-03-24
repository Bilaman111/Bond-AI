// Supabase Edge Function for User Data Deletion
// Deploy with: supabase functions deploy delete-user-data
// Required for GDPR/App Store compliance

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

interface DeleteUserDataRequest {
  device_id?: string
  device_token?: string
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
    const { device_id, device_token }: DeleteUserDataRequest = await req.json()

    // Initialize Supabase client
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    const supabase = createClient(supabaseUrl, supabaseKey)

    let deletedTokens = 0

    // Delete device tokens if device_token provided
    if (device_token) {
      const { error: tokenError, count } = await supabase
        .from('device_tokens')
        .delete({ count: 'exact' })
        .eq('token', device_token)

      if (!tokenError && count) {
        deletedTokens = count
      }
    }

    // Note: feedback and error_logs tables don't store device_id,
    // so they're essentially anonymous and cannot be specifically deleted.
    // This is by design for privacy - logs don't contain PII.

    // Return success response
    return new Response(
      JSON.stringify({
        success: true,
        message: 'User data deletion processed',
        deleted: {
          device_tokens: deletedTokens
        }
      }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    console.error('Error processing deletion:', error)
    return new Response(
      JSON.stringify({ error: 'Internal server error' }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})
