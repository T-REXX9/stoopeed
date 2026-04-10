import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Content-Type": "application/json",
};

if (!supabaseUrl || !serviceRoleKey) {
  console.error("Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY");
}

const admin = createClient(supabaseUrl, serviceRoleKey, {
  auth: { persistSession: false },
});

type SignupPayload = {
  email?: string;
  password?: string;
  username?: string;
  display_name?: string;
};

function jsonResponse(payload: unknown, status = 200) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: corsHeaders,
  });
}

function normalizeUsername(value: string) {
  return value.trim().toLowerCase();
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed." }, 405);
  }

  let payload: SignupPayload;

  try {
    payload = await req.json();
  } catch (_) {
    return jsonResponse({ error: "Invalid signup payload." }, 400);
  }

  const email = payload.email?.trim().toLowerCase() ?? "";
  const password = payload.password ?? "";
  const username = payload.username?.trim() ?? "";
  const displayName = payload.display_name?.trim() ?? username;

  if (!email || !password || !username) {
    return jsonResponse(
      { error: "Email, password, and username are required." },
      400,
    );
  }

  if (!RegExp(/^[^\s@]+@[^\s@]+\.[^\s@]+$/).test(email)) {
    return jsonResponse({ error: "Enter a valid email address." }, 400);
  }

  if (password.length < 8) {
    return jsonResponse(
      { error: "Password must be at least 8 characters long." },
      400,
    );
  }

  if (!RegExp(/^[a-z0-9_]{3,24}$/).test(normalizeUsername(username))) {
    return jsonResponse(
      {
        error:
          "Username must be 3-24 characters using lowercase letters, numbers, or underscores.",
      },
      400,
    );
  }

  const { data: existingProfile, error: usernameCheckError } = await admin
    .from("profiles")
    .select("id")
    .eq("username", normalizeUsername(username))
    .maybeSingle();

  if (usernameCheckError) {
    console.error("Username check failed", usernameCheckError);
    return jsonResponse({ error: "Unable to verify username availability." }, 500);
  }

  if (existingProfile != null) {
    return jsonResponse({ error: "Username is already taken." }, 409);
  }

  const { data, error } = await admin.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: {
      username: normalizeUsername(username),
      display_name: displayName.isEmpty ? normalizeUsername(username) : displayName,
    },
  });

  if (error) {
    const message = error.message.toLowerCase();

    if (message.contains("already been registered") ||
        message.contains("already registered") ||
        message.contains("duplicate")) {
      return jsonResponse({ error: "Email is already registered." }, 409);
    }

    console.error("Admin create user failed", error);
    return jsonResponse({ error: "Unable to create account right now." }, 500);
  }

  return jsonResponse({
    ok: true,
    user_id: data.user?.id,
    email,
  });
});
