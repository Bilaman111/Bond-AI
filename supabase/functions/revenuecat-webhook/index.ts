// RevenueCat Webhook Handler
// Receives subscription events and stores them in revenue_events table

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

// RevenueCat event types we care about
const TRACKED_EVENTS = [
  'INITIAL_PURCHASE',
  'RENEWAL',
  'CANCELLATION',
  'UNCANCELLATION',
  'NON_RENEWING_PURCHASE',
  'SUBSCRIPTION_PAUSED',
  'EXPIRATION',
  'BILLING_ISSUE',
  'PRODUCT_CHANGE',
]

interface RevenueCatEvent {
  type: string
  id: string
  event_timestamp_ms: number
  app_user_id: string
  original_app_user_id: string
  product_id: string
  entitlement_ids?: string[]
  period_type?: string
  purchased_at_ms?: number
  expiration_at_ms?: number
  store?: string
  environment?: string
  is_family_share?: boolean
  price_in_purchased_currency?: number
  currency?: string
  transaction_id?: string
  original_transaction_id?: string
  subscriber_attributes?: Record<string, { value: string; updated_at_ms: number }>
  cancellation_reason?: string
}

interface RevenueCatWebhook {
  api_version: string
  event: RevenueCatEvent
}

serve(async (req: Request) => {
  // Only accept POST requests
  if (req.method !== 'POST') {
    return new Response('Method not allowed', { status: 405 })
  }

  // Verify authorization header (optional but recommended)
  // You can set a webhook authorization key in RevenueCat dashboard
  const authHeader = req.headers.get('Authorization')
  const expectedAuth = Deno.env.get('REVENUECAT_WEBHOOK_AUTH')

  if (expectedAuth && authHeader !== `Bearer ${expectedAuth}`) {
    console.error('Unauthorized webhook request')
    return new Response('Unauthorized', { status: 401 })
  }

  try {
    const webhook: RevenueCatWebhook = await req.json()
    const event = webhook.event

    console.log(`Received RevenueCat event: ${event.type}`)

    // Skip events we don't track
    if (!TRACKED_EVENTS.includes(event.type)) {
      console.log(`Skipping untracked event type: ${event.type}`)
      return new Response(JSON.stringify({ status: 'skipped' }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      })
    }

    // Initialize Supabase client
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    const supabase = createClient(supabaseUrl, supabaseKey)

    // Determine subscription period from product ID
    let subscriptionPeriod = 'unknown'
    if (event.product_id) {
      if (event.product_id.toLowerCase().includes('monthly')) {
        subscriptionPeriod = 'monthly'
      } else if (event.product_id.toLowerCase().includes('yearly') ||
                 event.product_id.toLowerCase().includes('annual')) {
        subscriptionPeriod = 'yearly'
      } else if (event.product_id.toLowerCase().includes('lifetime')) {
        subscriptionPeriod = 'lifetime'
      }
    }

    // Map RevenueCat event type to our event type
    const eventTypeMapping: Record<string, string> = {
      'INITIAL_PURCHASE': 'purchase',
      'RENEWAL': 'renewal',
      'CANCELLATION': 'cancellation',
      'UNCANCELLATION': 'uncancellation',
      'NON_RENEWING_PURCHASE': 'purchase',
      'SUBSCRIPTION_PAUSED': 'paused',
      'EXPIRATION': 'expiration',
      'BILLING_ISSUE': 'billing_issue',
      'PRODUCT_CHANGE': 'product_change',
    }

    // Prepare record for insertion
    const revenueRecord = {
      device_id: event.original_app_user_id || event.app_user_id,
      event_type: eventTypeMapping[event.type] || event.type.toLowerCase(),
      product_id: event.product_id,
      price: event.price_in_purchased_currency || null,
      currency: event.currency || 'USD',
      subscription_period: subscriptionPeriod,
      transaction_id: event.transaction_id || null,
      original_transaction_id: event.original_transaction_id || null,
      purchase_date: event.purchased_at_ms
        ? new Date(event.purchased_at_ms).toISOString()
        : null,
      expiration_date: event.expiration_at_ms
        ? new Date(event.expiration_at_ms).toISOString()
        : null,
      store: event.store || 'app_store',
      environment: event.environment || 'PRODUCTION',
      cancellation_reason: event.cancellation_reason || null,
      event_properties: {
        revenuecat_event_id: event.id,
        period_type: event.period_type,
        entitlement_ids: event.entitlement_ids,
        is_family_share: event.is_family_share,
      },
    }

    // Insert into revenue_events table
    const { error } = await supabase
      .from('revenue_events')
      .insert([revenueRecord])

    if (error) {
      console.error('Failed to insert revenue event:', error)
      return new Response(JSON.stringify({ error: error.message }), {
        status: 500,
        headers: { 'Content-Type': 'application/json' },
      })
    }

    console.log(`Successfully stored ${event.type} event for ${revenueRecord.device_id}`)

    return new Response(JSON.stringify({ status: 'success' }), {
      status: 200,
      headers: { 'Content-Type': 'application/json' },
    })

  } catch (error) {
    console.error('Error processing webhook:', error)
    return new Response(JSON.stringify({ error: 'Internal server error' }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' },
    })
  }
})
