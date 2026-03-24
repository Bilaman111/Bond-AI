// Supabase Edge Function for Bond App Analytics
// Deploy with: supabase functions deploy analytics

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

// Valid event names for validation
const VALID_EVENTS = [
  // App Lifecycle
  'app_install',
  'app_open',
  'app_session_start',
  'app_session_end',

  // Onboarding Funnel
  'onboarding_started',
  'onboarding_step_viewed',
  'onboarding_profile_created',
  'onboarding_first_person_created',
  'onboarding_first_memory_created',
  'onboarding_first_date_created',
  'onboarding_completed',

  // Paywall & Purchases
  'paywall_viewed',
  'paywall_plan_selected',
  'purchase_started',
  'purchase_completed',
  'purchase_cancelled',
  'purchase_failed',
  'restore_started',
  'restore_completed',

  // Feature Usage
  'person_created',
  'person_viewed',
  'memory_created',
  'important_date_created',
  'reminder_created',
  'suggestion_requested',
  'suggestion_saved',
  'suggestion_copied',
  'ai_chat_opened',
  'ai_chat_message_sent',

  // Navigation
  'tab_viewed',
  'screen_viewed',
]

interface AnalyticsEvent {
  deviceId: string
  eventName: string
  eventCategory?: string
  eventProperties?: Record<string, unknown>
  appVersion: string
  osVersion?: string
  deviceModel?: string
  timestamp?: string
  sessionId?: string
}

interface BatchRequest {
  events: AnalyticsEvent[]
}

// Auto-categorize events based on name prefix
function categorizeEvent(eventName: string): string {
  if (eventName.startsWith('onboarding_')) return 'onboarding'
  if (eventName.startsWith('paywall_') || eventName.startsWith('purchase_') || eventName.startsWith('restore_')) return 'monetization'
  if (eventName.startsWith('app_')) return 'lifecycle'
  if (eventName.includes('suggestion') || eventName.includes('ai_chat')) return 'suggestions'
  if (eventName.includes('person') || eventName.includes('memory') || eventName.includes('date') || eventName.includes('reminder')) return 'features'
  if (eventName.includes('tab') || eventName.includes('screen')) return 'navigation'
  return 'general'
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

    const body = await req.json()

    // Support both single event and batch
    const events: AnalyticsEvent[] = body.events || [body]

    // Validate events
    for (const event of events) {
      if (!event.deviceId || !event.eventName || !event.appVersion) {
        return new Response(
          JSON.stringify({ error: 'Missing required fields: deviceId, eventName, appVersion' }),
          { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        )
      }

      // Log unknown events for debugging (but still accept them for forward compatibility)
      if (!VALID_EVENTS.includes(event.eventName)) {
        console.warn(`Unknown event: ${event.eventName}`)
      }
    }

    // Initialize Supabase client
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    const supabase = createClient(supabaseUrl, supabaseKey)

    // Transform events for insertion
    const records = events.map(event => ({
      device_id: event.deviceId,
      event_name: event.eventName,
      event_category: event.eventCategory || categorizeEvent(event.eventName),
      event_properties: event.eventProperties || {},
      app_version: event.appVersion,
      os_version: event.osVersion || 'unknown',
      device_model: event.deviceModel || null,
      timestamp: event.timestamp || new Date().toISOString(),
      session_id: event.sessionId || null,
    }))

    // Batch insert
    const { error } = await supabase
      .from('analytics_events')
      .insert(records)

    if (error) {
      console.error('Database error:', error)
      return new Response(
        JSON.stringify({ error: 'Failed to save analytics events' }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      )
    }

    return new Response(
      JSON.stringify({
        success: true,
        count: events.length
      }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    console.error('Error processing analytics:', error)
    return new Response(
      JSON.stringify({ error: 'Internal server error' }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})
