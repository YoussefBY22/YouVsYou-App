// Supabase Edge Function: turns a messy voice transcript into a structured plan.
// Deploy:  supabase functions deploy voice-plan
// Secrets: supabase secrets set ANTHROPIC_API_KEY=sk-ant-...   (or OPENAI_API_KEY=...)
// Optional: supabase secrets set AI_MODEL=claude-haiku-5-5
// The function requires a signed-in user (the app sends its JWT), so the API key never leaves the server.

const SYSTEM = `You organize spoken notes into an actionable plan for a personal life-management app.
The user speaks freely (English or French, possibly mixed, Tunisian context), repeats himself and uses filler words.
Return ONLY a JSON object, no markdown, matching exactly:
{"project":{"name":string,"summary":string,"kind":"work"|"learning"|"fitness"|"faith"|"personal"|"side","endInDays":number|null},
 "cleanTranscript":string,
 "tasks":[{"title":string,"notes":string,"estimateMin":number,"dayOffset":number,"priority":0|1|2,"recurrence":"none"|"daily"|"weekdays"|"weekly","subtasks":string[],"afterPrevious":boolean}],
 "milestones":[{"title":string,"dayOffset":number}]}
Rules:
- cleanTranscript: the same ideas, punctuated, de-duplicated, filler removed, in the user's language.
- Merge duplicates. Order tasks logically (dependencies first). Titles: short imperative, max 8 words, user's language.
- estimateMin: realistic (15–240). dayOffset: days from today (0 = today); spread work realistically, ~2–4 focused hours per weekday
  because the user has a 9-to-5 job; weekends can hold more.
- Phases / steps / stages ("the first phase is X, it consists of A, B, C") → ONE task per phase titled X with subtasks [A, B, C]; every phase after the first has afterPrevious true. Never drop the first phase.
- Recurring practice (e.g. "every day 20 push-ups", "memorize 5 verses daily") → recurrence "daily" with dayOffset 0.
- priority 2 only for what the user calls important/urgent/first.
- Add 1–4 milestones when the plan spans more than a week. endInDays = realistic total duration.
- kind: Quran/prayer/islamic → faith; sport/calisthenics → fitness; courses/certifications → learning; job/clients → work.`;

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type",
};

function extractJson(text: string): unknown {
  const a = text.indexOf("{");
  const b = text.lastIndexOf("}");
  if (a < 0 || b <= a) throw new Error("Model did not return JSON");
  return JSON.parse(text.slice(a, b + 1));
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    const auth = req.headers.get("Authorization") ?? "";
    if (!auth.startsWith("Bearer ")) return new Response(JSON.stringify({ error: "unauthorized" }), { status: 401, headers: cors });

    const { transcript, today, lang, existingProject } = await req.json();
    if (!transcript || String(transcript).trim().length < 3) {
      return new Response(JSON.stringify({ error: "empty transcript" }), { status: 400, headers: cors });
    }
    const user = `Today is ${today}. Interface language: ${lang ?? "en"}.` +
      (existingProject ? ` Add tasks to the existing project "${existingProject}" (keep that name).` : "") +
      `\n\nTranscript:\n"""${String(transcript).slice(0, 20000)}"""`;

    const anthropic = Deno.env.get("ANTHROPIC_API_KEY");
    const openai = Deno.env.get("OPENAI_API_KEY");
    let text = "";
    if (anthropic) {
      const r = await fetch("https://api.anthropic.com/v1/messages", {
        method: "POST",
        headers: { "x-api-key": anthropic, "anthropic-version": "2023-06-01", "content-type": "application/json" },
        body: JSON.stringify({
          model: Deno.env.get("AI_MODEL") ?? "claude-haiku-5-5",
          max_tokens: 4000,
          system: SYSTEM,
          messages: [{ role: "user", content: user }],
        }),
      });
      if (!r.ok) throw new Error(`Anthropic ${r.status}: ${await r.text()}`);
      const j = await r.json();
      text = (j.content ?? []).map((c: { text?: string }) => c.text ?? "").join("");
    } else if (openai) {
      const r = await fetch("https://api.openai.com/v1/chat/completions", {
        method: "POST",
        headers: { Authorization: `Bearer ${openai}`, "content-type": "application/json" },
        body: JSON.stringify({
          model: Deno.env.get("AI_MODEL") ?? "gpt-4o-mini",
          response_format: { type: "json_object" },
          messages: [{ role: "system", content: SYSTEM }, { role: "user", content: user }],
        }),
      });
      if (!r.ok) throw new Error(`OpenAI ${r.status}: ${await r.text()}`);
      const j = await r.json();
      text = j.choices?.[0]?.message?.content ?? "";
    } else {
      throw new Error("No ANTHROPIC_API_KEY or OPENAI_API_KEY secret set");
    }
    return new Response(JSON.stringify(extractJson(text)), { headers: { ...cors, "content-type": "application/json" } });
  } catch (e) {
    return new Response(JSON.stringify({ error: String(e) }), { status: 500, headers: { ...cors, "content-type": "application/json" } });
  }
});
