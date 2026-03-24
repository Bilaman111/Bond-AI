import "jsr:@supabase/functions-js/edge-runtime.d.ts"

const OPENAI_API_KEY = Deno.env.get('OPENAI_API_KEY')

interface PersonContext {
  name: string
  relationshipType: string
  zodiac?: string
  memories: string[]
  upcomingDates: { type: string; date: string }[]
}

interface SuggestionRequest {
  personContext: PersonContext
  category?: string
  location?: string
  mode?: string
  // For vision-text mode
  screenshotBase64?: string
  tone?: string
  // For chat-reply mode
  intent?: string
  conversation?: string
  // For conversational mode
  userMessage?: string
}

interface SuggestionDTO {
  title?: string
  content: string
  rationale: string
  sourceURL?: string
}

Deno.serve(async (req) => {
  // Handle CORS
  if (req.method === 'OPTIONS') {
    return new Response(null, {
      headers: {
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Methods': 'POST, OPTIONS',
        'Access-Control-Allow-Headers': 'Content-Type',
      },
    })
  }

  try {
    const body: SuggestionRequest = await req.json()
    const { mode } = body

    // Conversational mode returns different response structure
    if (mode === 'conversational') {
      const result = await generateConversationalResponse(body)
      return new Response(
        JSON.stringify(result),
        {
          headers: {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*',
          },
        }
      )
    }

    let suggestions: SuggestionDTO[]

    if (mode === 'vision-text') {
      // Vision-based text suggestions from screenshot
      suggestions = await generateVisionTextSuggestions(body)
    } else if (mode === 'chat-reply') {
      // Chat reply suggestions
      suggestions = await generateChatReplies(body)
    } else {
      // Standard category-based suggestions
      suggestions = await generateCategorySuggestions(body)
    }

    return new Response(
      JSON.stringify({ suggestions }),
      {
        headers: {
          'Content-Type': 'application/json',
          'Access-Control-Allow-Origin': '*',
        },
      }
    )
  } catch (error) {
    console.error('Error:', error)
    return new Response(
      JSON.stringify({ error: 'Internal server error' }),
      {
        status: 500,
        headers: {
          'Content-Type': 'application/json',
          'Access-Control-Allow-Origin': '*',
        },
      }
    )
  }
})

// Vision-based text suggestions from screenshot using GPT-4 Vision
async function generateVisionTextSuggestions(body: SuggestionRequest): Promise<SuggestionDTO[]> {
  const { personContext, screenshotBase64, tone } = body

  if (!screenshotBase64) {
    throw new Error('Screenshot is required for vision-text mode')
  }

  const toneInstructions = getToneInstructions(tone || 'calm')
  const personInfo = buildPersonInfo(personContext)

  const response = await fetch('https://api.openai.com/v1/chat/completions', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${OPENAI_API_KEY}`,
    },
    body: JSON.stringify({
      model: 'gpt-4o',
      max_tokens: 1024,
      messages: [
        {
          role: 'system',
          content: `You are a helpful assistant that analyzes conversation screenshots and suggests thoughtful replies. Always respond with valid JSON.`,
        },
        {
          role: 'user',
          content: [
            {
              type: 'image_url',
              image_url: {
                url: `data:image/png;base64,${screenshotBase64}`,
              },
            },
            {
              type: 'text',
              text: `CONTEXT ABOUT THE PERSON:
${personInfo}

TONE INSTRUCTIONS:
${toneInstructions}

Please analyze this conversation screenshot and generate 5 reply suggestions. Each suggestion should:
1. Be contextually appropriate based on the conversation
2. Match the requested tone
3. Feel natural and authentic, not robotic
4. Be between 1-3 sentences

Respond ONLY in this exact JSON format, no other text:
{
  "suggestions": [
    { "content": "The reply text", "rationale": "Brief explanation" },
    { "content": "The reply text", "rationale": "Brief explanation" },
    { "content": "The reply text", "rationale": "Brief explanation" },
    { "content": "The reply text", "rationale": "Brief explanation" },
    { "content": "The reply text", "rationale": "Brief explanation" }
  ]
}`,
            },
          ],
        },
      ],
    }),
  })

  if (!response.ok) {
    const errorText = await response.text()
    console.error('OpenAI API error:', errorText)
    throw new Error(`OpenAI API error: ${response.status}`)
  }

  const data = await response.json()
  const textContent = data.choices?.[0]?.message?.content || ''

  // Parse JSON from response
  const jsonMatch = textContent.match(/\{[\s\S]*\}/)
  if (!jsonMatch) {
    console.error('Could not parse AI response:', textContent)
    throw new Error('Could not parse AI response')
  }

  const parsed = JSON.parse(jsonMatch[0])
  return parsed.suggestions || []
}

// Conversational AI response for interactive chat
async function generateConversationalResponse(body: SuggestionRequest): Promise<{ message: string; suggestions?: string[] }> {
  const { personContext, category, conversation, userMessage } = body

  const personInfo = buildPersonInfo(personContext)
  const categoryContext = getConversationalCategoryContext(category || 'text')

  const response = await fetch('https://api.openai.com/v1/chat/completions', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${OPENAI_API_KEY}`,
    },
    body: JSON.stringify({
      model: 'gpt-4o',
      max_tokens: 1024,
      messages: [
        {
          role: 'system',
          content: `You are a friendly, casual assistant helping someone with their relationship with ${personContext.name}. You talk like a helpful friend - warm, natural, and conversational. Use everyday language, not formal AI-speak.

${categoryContext}

IMPORTANT GUIDELINES:
- Be conversational and friendly, like texting a friend
- Use casual language (contractions, "gonna", "kinda", etc.)
- Keep responses concise - 1-2 sentences for follow-up questions
- When you have enough context, provide 3 specific suggestions
- Base suggestions on what you know about ${personContext.name}

Always respond in this JSON format:
{
  "message": "Your conversational response here",
  "suggestions": ["suggestion 1", "suggestion 2", "suggestion 3"] or null if asking for more info
}`
        },
        {
          role: 'user',
          content: `WHAT YOU KNOW ABOUT ${personContext.name.toUpperCase()}:
${personInfo}

CONVERSATION SO FAR:
${conversation || 'Just started'}

USER'S LATEST MESSAGE:
${userMessage}

Respond naturally as a helpful friend. If you need more info to give good suggestions, ask a casual follow-up question. If you have enough context, provide 3 personalized suggestions.`
        },
      ],
    }),
  })

  if (!response.ok) {
    const errorText = await response.text()
    console.error('OpenAI API error:', errorText)
    throw new Error(`OpenAI API error: ${response.status}`)
  }

  const data = await response.json()
  const textContent = data.choices?.[0]?.message?.content || ''

  // Parse JSON from response
  const jsonMatch = textContent.match(/\{[\s\S]*\}/)
  if (!jsonMatch) {
    console.error('Could not parse AI response:', textContent)
    // Fallback response
    return {
      message: "Hmm, let me think about that. Can you tell me a bit more about what you're looking for?",
      suggestions: null
    }
  }

  const parsed = JSON.parse(jsonMatch[0])
  return {
    message: parsed.message || "Got it! Let me think of some ideas...",
    suggestions: parsed.suggestions || null
  }
}

function getConversationalCategoryContext(category: string): string {
  switch (category) {
    case 'date':
      return `You're helping plan a date or hangout. Ask about vibe (romantic, adventurous, chill, foodie), occasion, budget, or preferences. When ready, suggest 3 specific date ideas.`
    case 'gift':
      return `You're helping find a gift. Ask about occasion, budget, if they prefer experiences or physical gifts, or any hints they've dropped. When ready, suggest 3 specific gift ideas.`
    case 'text':
      return `You're helping craft a message. Ask about the situation (reaching out, responding, apologizing, flirting), the vibe they want, or what they're trying to communicate. When ready, suggest 3 message options.`
    default:
      return `You're helping with relationship advice. Ask clarifying questions and provide helpful suggestions.`
  }
}

// Chat reply suggestions (legacy mode)
async function generateChatReplies(body: SuggestionRequest): Promise<SuggestionDTO[]> {
  const { personContext, intent, conversation } = body

  const toneInstructions = getToneInstructions(intent || 'calm')
  const personInfo = buildPersonInfo(personContext)

  const response = await fetch('https://api.openai.com/v1/chat/completions', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${OPENAI_API_KEY}`,
    },
    body: JSON.stringify({
      model: 'gpt-4o',
      max_tokens: 1024,
      messages: [
        {
          role: 'system',
          content: `You are a helpful assistant that suggests thoughtful text message replies. Always respond with valid JSON.`,
        },
        {
          role: 'user',
          content: `CONTEXT ABOUT THE PERSON:
${personInfo}

TONE INSTRUCTIONS:
${toneInstructions}

CONVERSATION:
${conversation}

Please generate 5 reply suggestions. Each should:
1. Be contextually appropriate
2. Match the requested tone
3. Feel natural and authentic
4. Be between 1-3 sentences

Respond ONLY in this exact JSON format, no other text:
{
  "suggestions": [
    { "content": "The reply text", "rationale": "Brief explanation" },
    { "content": "The reply text", "rationale": "Brief explanation" },
    { "content": "The reply text", "rationale": "Brief explanation" },
    { "content": "The reply text", "rationale": "Brief explanation" },
    { "content": "The reply text", "rationale": "Brief explanation" }
  ]
}`,
        },
      ],
    }),
  })

  if (!response.ok) {
    throw new Error(`OpenAI API error: ${response.status}`)
  }

  const data = await response.json()
  const textContent = data.choices?.[0]?.message?.content || ''

  const jsonMatch = textContent.match(/\{[\s\S]*\}/)
  if (!jsonMatch) {
    throw new Error('Could not parse AI response')
  }

  const parsed = JSON.parse(jsonMatch[0])
  return parsed.suggestions || []
}

// Standard category-based suggestions
async function generateCategorySuggestions(body: SuggestionRequest): Promise<SuggestionDTO[]> {
  const { personContext, category, location, mode } = body

  const personInfo = buildPersonInfo(personContext)
  const categoryPrompt = getCategoryPrompt(category || 'text', location, mode)

  // Use specialized system prompt for location-based date suggestions
  const isLocationDate = category === 'date' && mode === 'location' && location
  const systemPrompt = isLocationDate
    ? `You are a local guide assistant that ONLY recommends REAL, verified venues and places. You must be factually accurate - never make up venue names or websites. If you're not certain a place exists, use a Google Maps search URL instead of a fake website. Always respond with valid JSON.`
    : `You are a helpful assistant that provides personalized suggestions for maintaining relationships. Always respond with valid JSON.`

  // Include sourceURL in format for date suggestions
  const jsonFormat = isLocationDate
    ? `{
  "suggestions": [
    {
      "title": "Actual venue name",
      "content": "Description with address/neighborhood",
      "rationale": "Why this suits them",
      "sourceURL": "Real website or Google Maps link"
    }
  ]
}`
    : `{
  "suggestions": [
    {
      "title": "Short title (optional)",
      "content": "The main suggestion text",
      "rationale": "Brief explanation of why this works"
    }
  ]
}`

  const response = await fetch('https://api.openai.com/v1/chat/completions', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${OPENAI_API_KEY}`,
    },
    body: JSON.stringify({
      model: 'gpt-4o',
      max_tokens: 1024,
      messages: [
        {
          role: 'system',
          content: systemPrompt,
        },
        {
          role: 'user',
          content: `CONTEXT ABOUT THE PERSON:
${personInfo}

${categoryPrompt}

Respond ONLY in this exact JSON format (generate 5 suggestions), no other text:
${jsonFormat}`,
        },
      ],
    }),
  })

  if (!response.ok) {
    throw new Error(`OpenAI API error: ${response.status}`)
  }

  const data = await response.json()
  const textContent = data.choices?.[0]?.message?.content || ''

  const jsonMatch = textContent.match(/\{[\s\S]*\}/)
  if (!jsonMatch) {
    throw new Error('Could not parse AI response')
  }

  const parsed = JSON.parse(jsonMatch[0])
  return parsed.suggestions || []
}

function buildPersonInfo(context: PersonContext): string {
  let info = `Name: ${context.name}\nRelationship: ${context.relationshipType}`

  if (context.zodiac) {
    info += `\nZodiac: ${context.zodiac}`
  }

  if (context.memories && context.memories.length > 0) {
    info += `\n\nNotes about them:\n${context.memories.map(m => `- ${m}`).join('\n')}`
  }

  if (context.upcomingDates && context.upcomingDates.length > 0) {
    info += `\n\nUpcoming dates:\n${context.upcomingDates.map(d => `- ${d.type}: ${d.date}`).join('\n')}`
  }

  return info
}

function getToneInstructions(tone: string): string {
  switch (tone) {
    case 'flirty':
      return 'Be playful, charming, and subtly flirtatious. Use light teasing, compliments, and create a warm, fun energy. Keep it tasteful and not too forward.'
    case 'direct':
      return 'Be clear, confident, and straightforward. Get to the point while still being warm. No ambiguity or beating around the bush.'
    case 'calm':
    default:
      return 'Be relaxed, thoughtful, and emotionally measured. Show genuine interest without being too eager. Create a comfortable, low-pressure vibe.'
  }
}

function getCategoryPrompt(category: string, location?: string, mode?: string): string {
  switch (category) {
    case 'text':
      return `Generate 5 thoughtful text message suggestions for casually checking in with this person. Messages should:
- Feel natural and authentic
- Be low-pressure
- Show genuine interest
- Be between 1-3 sentences`

    case 'date':
      if (mode === 'location' && location) {
        return `Generate 5 date ideas within 30km of ${location}. CRITICAL REQUIREMENTS:

1. ONLY suggest REAL venues, restaurants, attractions, or experiences that ACTUALLY EXIST in ${location}
2. Each suggestion MUST include a real, working website URL or Google Maps link
3. DO NOT make up or hallucinate any venue names - only use places you are confident exist
4. Include the actual address or neighborhood where the venue is located
5. Consider the person's interests from the notes when selecting venues
6. Be suitable for their relationship type

For the sourceURL field, provide:
- The venue's official website if you know it exists
- OR format as: https://www.google.com/maps/search/[venue+name]+${location.replace(/ /g, '+')}

Each suggestion should include:
- title: The actual venue or experience name
- content: Brief description of what makes this a good date there
- rationale: Why this suits the person based on their notes
- sourceURL: Real website or Google Maps search link`
      } else {
        return `Generate 5 date ideas based on the person's preferences and notes. Each should:
- Be personalized to their interests
- Include a brief rationale
- Be creative and thoughtful
- Suggest specific types of activities that would appeal to them`
      }

    case 'gift':
      return `Generate 5 thoughtful gift suggestions for this person. Each should:
- Be personalized based on their interests from the notes
- Range from simple to more elaborate
- Include a brief rationale
- Consider upcoming dates if relevant`

    case 'connection':
      return `Generate 5 ways to meaningfully connect with this person. Each should:
- Be actionable and specific
- Consider their personality and interests
- Include a brief rationale
- Build deeper connection`

    case 'periodCare':
      return `Generate 5 supportive suggestions for being there during their menstrual cycle. Each should:
- Be thoughtful and considerate
- Not be patronizing or presumptuous
- Include a brief rationale
- Focus on comfort and care`

    case 'mood':
      return `Generate 5 ways to brighten this person's day. Each should:
- Be uplifting and positive
- Be personalized to their interests
- Include a brief rationale
- Be easy to do`

    default:
      return `Generate 5 thoughtful suggestions for strengthening your connection with this person.`
  }
}
