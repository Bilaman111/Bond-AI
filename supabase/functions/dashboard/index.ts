// Bond Analytics Dashboard
// Serves a web dashboard for viewing analytics metrics

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

// HTML Dashboard Template
const dashboardHTML = `
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Bond Analytics Dashboard</title>
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background: #0f1419;
            color: #fff;
            min-height: 100vh;
            padding: 24px;
        }
        .header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            margin-bottom: 32px;
        }
        .header h1 {
            font-size: 28px;
            font-weight: 700;
            background: linear-gradient(135deg, #6BBBAD, #E87B6D);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
        }
        .header .refresh-btn {
            background: #1a2129;
            border: 1px solid #2d3740;
            color: #8899a6;
            padding: 10px 20px;
            border-radius: 8px;
            cursor: pointer;
            font-size: 14px;
            transition: all 0.2s;
        }
        .header .refresh-btn:hover {
            background: #242d38;
            color: #fff;
        }
        .grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(240px, 1fr));
            gap: 16px;
            margin-bottom: 32px;
        }
        .card {
            background: #1a2129;
            border: 1px solid #2d3740;
            border-radius: 16px;
            padding: 24px;
        }
        .card.large { grid-column: span 2; }
        .card-label {
            font-size: 12px;
            font-weight: 600;
            color: #8899a6;
            text-transform: uppercase;
            letter-spacing: 1px;
            margin-bottom: 8px;
        }
        .card-value {
            font-size: 36px;
            font-weight: 700;
            color: #fff;
        }
        .card-value.teal { color: #6BBBAD; }
        .card-value.coral { color: #E87B6D; }
        .card-value.purple { color: #9B7ED9; }
        .card-value.blue { color: #4A90D9; }
        .card-subtitle {
            font-size: 13px;
            color: #8899a6;
            margin-top: 4px;
        }
        .section-title {
            font-size: 18px;
            font-weight: 600;
            color: #fff;
            margin-bottom: 16px;
        }
        .funnel {
            display: flex;
            align-items: stretch;
            gap: 8px;
            margin-bottom: 32px;
        }
        .funnel-step {
            flex: 1;
            background: #1a2129;
            border: 1px solid #2d3740;
            border-radius: 12px;
            padding: 16px;
            text-align: center;
        }
        .funnel-step .step-name {
            font-size: 11px;
            font-weight: 600;
            color: #8899a6;
            text-transform: uppercase;
            letter-spacing: 0.5px;
        }
        .funnel-step .step-value {
            font-size: 28px;
            font-weight: 700;
            color: #fff;
            margin: 8px 0;
        }
        .funnel-step .step-rate {
            font-size: 13px;
            color: #6BBBAD;
        }
        .chart-container {
            background: #1a2129;
            border: 1px solid #2d3740;
            border-radius: 16px;
            padding: 24px;
            margin-bottom: 32px;
        }
        .loading {
            display: flex;
            align-items: center;
            justify-content: center;
            min-height: 200px;
            color: #8899a6;
        }
        .error {
            background: rgba(232, 123, 109, 0.1);
            border: 1px solid rgba(232, 123, 109, 0.3);
            color: #E87B6D;
            padding: 16px;
            border-radius: 12px;
            margin-bottom: 16px;
        }
        .table {
            width: 100%;
            border-collapse: collapse;
        }
        .table th, .table td {
            padding: 12px 16px;
            text-align: left;
            border-bottom: 1px solid #2d3740;
        }
        .table th {
            font-size: 11px;
            font-weight: 600;
            color: #8899a6;
            text-transform: uppercase;
            letter-spacing: 0.5px;
        }
        .table td {
            font-size: 14px;
            color: #fff;
        }
        @media (max-width: 768px) {
            .card.large { grid-column: span 1; }
            .funnel { flex-direction: column; }
        }
    </style>
</head>
<body>
    <div class="header">
        <h1>Bond Analytics</h1>
        <button class="refresh-btn" onclick="loadData()">Refresh</button>
    </div>

    <div id="error-container"></div>

    <!-- Key Metrics -->
    <div class="grid">
        <div class="card">
            <div class="card-label">Total Installs</div>
            <div class="card-value teal" id="total-installs">-</div>
            <div class="card-subtitle">All time</div>
        </div>
        <div class="card">
            <div class="card-label">Total Revenue</div>
            <div class="card-value coral" id="total-revenue">-</div>
            <div class="card-subtitle">Lifetime</div>
        </div>
        <div class="card">
            <div class="card-label">Revenue / Install</div>
            <div class="card-value purple" id="rpi">-</div>
            <div class="card-subtitle">Lifetime</div>
        </div>
        <div class="card">
            <div class="card-label">Conversion Rate</div>
            <div class="card-value blue" id="conversion-rate">-</div>
            <div class="card-subtitle">Install to paid</div>
        </div>
    </div>

    <!-- Conversion Funnel -->
    <div class="section-title">Conversion Funnel (Last 30 Days)</div>
    <div class="funnel" id="funnel-container">
        <div class="loading">Loading funnel data...</div>
    </div>

    <!-- Revenue Breakdown -->
    <div class="section-title">Revenue Breakdown</div>
    <div class="grid">
        <div class="card">
            <div class="card-label">Monthly Subscriptions</div>
            <div class="card-value" id="monthly-revenue">-</div>
        </div>
        <div class="card">
            <div class="card-label">Yearly Subscriptions</div>
            <div class="card-value" id="yearly-revenue">-</div>
        </div>
    </div>

    <!-- Feature Usage Chart -->
    <div class="section-title">Feature Usage (Last 7 Days)</div>
    <div class="chart-container">
        <canvas id="feature-chart"></canvas>
    </div>

    <!-- Recent Events -->
    <div class="section-title">Recent Events</div>
    <div class="card large">
        <table class="table">
            <thead>
                <tr>
                    <th>Event</th>
                    <th>Category</th>
                    <th>Device</th>
                    <th>Time</th>
                </tr>
            </thead>
            <tbody id="recent-events">
                <tr><td colspan="4" class="loading">Loading...</td></tr>
            </tbody>
        </table>
    </div>

    <script>
        const SUPABASE_URL = '{{SUPABASE_URL}}';
        const SUPABASE_ANON_KEY = '{{SUPABASE_ANON_KEY}}';

        // Initialize Supabase client
        const supabase = window.supabase ? supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY) : null;

        let featureChart = null;

        async function loadData() {
            try {
                // Load funnel metrics
                const funnelRes = await fetch(SUPABASE_URL + '/rest/v1/funnel_metrics?select=*', {
                    headers: { 'apikey': SUPABASE_ANON_KEY }
                });
                if (funnelRes.ok) {
                    const funnel = await funnelRes.json();
                    if (funnel.length > 0) {
                        renderFunnel(funnel[0]);
                        document.getElementById('total-installs').textContent = funnel[0].installs?.toLocaleString() || '0';

                        // Calculate conversion rate
                        const convRate = funnel[0].installs > 0
                            ? ((funnel[0].purchases / funnel[0].installs) * 100).toFixed(1) + '%'
                            : '0%';
                        document.getElementById('conversion-rate').textContent = convRate;
                    }
                }

                // Load revenue metrics
                const revenueRes = await fetch(SUPABASE_URL + '/rest/v1/revenue_metrics?select=*', {
                    headers: { 'apikey': SUPABASE_ANON_KEY }
                });
                if (revenueRes.ok) {
                    const revenue = await revenueRes.json();
                    if (revenue.length > 0) {
                        document.getElementById('total-revenue').textContent = '$' + Number(revenue[0].total_revenue || 0).toFixed(2);
                        document.getElementById('rpi').textContent = '$' + Number(revenue[0].revenue_per_install || 0).toFixed(2);
                        document.getElementById('monthly-revenue').textContent = '$' + Number(revenue[0].monthly_revenue || 0).toFixed(2);
                        document.getElementById('yearly-revenue').textContent = '$' + Number(revenue[0].yearly_revenue || 0).toFixed(2);
                    }
                }

                // Load feature usage
                const featureRes = await fetch(
                    SUPABASE_URL + '/rest/v1/daily_feature_usage?select=*&order=date.desc&limit=50',
                    { headers: { 'apikey': SUPABASE_ANON_KEY } }
                );
                if (featureRes.ok) {
                    const features = await featureRes.json();
                    renderFeatureChart(features);
                }

                // Load recent events
                const eventsRes = await fetch(
                    SUPABASE_URL + '/rest/v1/analytics_events?select=event_name,event_category,device_id,timestamp&order=timestamp.desc&limit=20',
                    { headers: { 'apikey': SUPABASE_ANON_KEY } }
                );
                if (eventsRes.ok) {
                    const events = await eventsRes.json();
                    renderRecentEvents(events);
                }

            } catch (error) {
                console.error('Error loading data:', error);
                document.getElementById('error-container').innerHTML =
                    '<div class="error">Failed to load data. Please check your connection.</div>';
            }
        }

        function renderFunnel(data) {
            const steps = [
                { name: 'Install', value: data.installs, rate: '100%' },
                { name: 'Onboarding', value: data.onboarding_started, rate: calcRate(data.onboarding_started, data.installs) },
                { name: 'First Person', value: data.first_person, rate: calcRate(data.first_person, data.onboarding_started) },
                { name: 'First Memory', value: data.first_memory, rate: calcRate(data.first_memory, data.first_person) },
                { name: 'Paywall', value: data.paywall_views, rate: calcRate(data.paywall_views, data.first_memory) },
                { name: 'Purchase', value: data.purchases, rate: calcRate(data.purchases, data.paywall_views) }
            ];

            document.getElementById('funnel-container').innerHTML = steps.map(step => \`
                <div class="funnel-step">
                    <div class="step-name">\${step.name}</div>
                    <div class="step-value">\${(step.value || 0).toLocaleString()}</div>
                    <div class="step-rate">\${step.rate}</div>
                </div>
            \`).join('');
        }

        function calcRate(current, previous) {
            if (!previous || previous === 0) return '-';
            return ((current / previous) * 100).toFixed(1) + '%';
        }

        function renderFeatureChart(data) {
            // Group by event name and sum counts
            const grouped = {};
            data.forEach(item => {
                if (!grouped[item.event_name]) {
                    grouped[item.event_name] = 0;
                }
                grouped[item.event_name] += item.count;
            });

            const labels = Object.keys(grouped).slice(0, 10);
            const values = labels.map(l => grouped[l]);

            const ctx = document.getElementById('feature-chart').getContext('2d');

            if (featureChart) {
                featureChart.destroy();
            }

            featureChart = new Chart(ctx, {
                type: 'bar',
                data: {
                    labels: labels.map(l => l.replace(/_/g, ' ')),
                    datasets: [{
                        label: 'Event Count',
                        data: values,
                        backgroundColor: 'rgba(107, 187, 173, 0.7)',
                        borderColor: '#6BBBAD',
                        borderWidth: 1,
                        borderRadius: 6
                    }]
                },
                options: {
                    responsive: true,
                    plugins: {
                        legend: { display: false }
                    },
                    scales: {
                        y: {
                            beginAtZero: true,
                            grid: { color: '#2d3740' },
                            ticks: { color: '#8899a6' }
                        },
                        x: {
                            grid: { display: false },
                            ticks: { color: '#8899a6', maxRotation: 45 }
                        }
                    }
                }
            });
        }

        function renderRecentEvents(events) {
            const tbody = document.getElementById('recent-events');
            if (events.length === 0) {
                tbody.innerHTML = '<tr><td colspan="4" style="color: #8899a6;">No events yet</td></tr>';
                return;
            }

            tbody.innerHTML = events.map(e => \`
                <tr>
                    <td>\${e.event_name.replace(/_/g, ' ')}</td>
                    <td>\${e.event_category}</td>
                    <td>\${e.device_id.substring(0, 8)}...</td>
                    <td>\${formatTime(e.timestamp)}</td>
                </tr>
            \`).join('');
        }

        function formatTime(timestamp) {
            const date = new Date(timestamp);
            const now = new Date();
            const diff = now - date;

            if (diff < 60000) return 'Just now';
            if (diff < 3600000) return Math.floor(diff / 60000) + 'm ago';
            if (diff < 86400000) return Math.floor(diff / 3600000) + 'h ago';
            return date.toLocaleDateString();
        }

        // Load data on page load
        loadData();

        // Auto-refresh every 30 seconds
        setInterval(loadData, 30000);
    </script>
</body>
</html>
`

serve(async (req: Request) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response(null, {
      headers: {
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Methods': 'GET, OPTIONS',
        'Access-Control-Allow-Headers': 'Content-Type',
      },
    })
  }

  // Only allow GET requests
  if (req.method !== 'GET') {
    return new Response('Method not allowed', { status: 405 })
  }

  // Basic auth check (optional - set DASHBOARD_PASSWORD in env)
  const authPassword = Deno.env.get('DASHBOARD_PASSWORD')
  if (authPassword) {
    const authHeader = req.headers.get('Authorization')
    if (!authHeader || !authHeader.startsWith('Basic ')) {
      return new Response('Authentication required', {
        status: 401,
        headers: {
          'WWW-Authenticate': 'Basic realm="Bond Analytics Dashboard"',
        },
      })
    }

    const base64Credentials = authHeader.split(' ')[1]
    const credentials = atob(base64Credentials)
    const [, password] = credentials.split(':')

    if (password !== authPassword) {
      return new Response('Invalid credentials', { status: 401 })
    }
  }

  // Replace placeholders with actual values
  const supabaseUrl = Deno.env.get('SUPABASE_URL') || ''
  const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY') || ''

  const html = dashboardHTML
    .replace('{{SUPABASE_URL}}', supabaseUrl)
    .replace('{{SUPABASE_ANON_KEY}}', supabaseAnonKey)

  return new Response(html, {
    headers: {
      'Content-Type': 'text/html; charset=utf-8',
      'Cache-Control': 'no-cache',
    },
  })
})
