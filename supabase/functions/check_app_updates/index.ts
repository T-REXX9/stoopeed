import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Content-Type": "application/json",
};

function jsonResponse(data: unknown, status: number = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: corsHeaders,
  });
}

type CheckUpdatePayload = {
  current_version: string;
  current_build_number: number;
  platform: "android" | "ios";
  locale?: string;
};

// Use anon key for public read access to app_updates
const client = createClient(supabaseUrl, supabaseAnonKey, {
  auth: { persistSession: false },
});

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed." }, 405);
  }

  let payload: CheckUpdatePayload;
  try {
    payload = await req.json();
  } catch (_) {
    return jsonResponse({ error: "Invalid request payload." }, 400);
  }

  const { current_version, current_build_number, platform } = payload;

  if (!current_version || !current_build_number || !platform) {
    return jsonResponse(
      { error: "Missing required fields: current_version, current_build_number, platform" },
      400
    );
  }

  try {
    console.log(`[CHECK_UPDATES] Checking for updates: version=${current_version}, build=${current_build_number}, platform=${platform}`);

    const { data: updates, error } = await client
      .from("app_updates")
      .select("*")
      .eq("is_active", true)
      .in("platform", [platform, "all"])
      .order("build_number", { ascending: false })
      .limit(1);

    if (error) {
      console.error("Database error:", error);
      return jsonResponse(
        { error: "Failed to check for updates", update_available: false },
        500
      );
    }

    if (!updates || updates.length === 0) {
      return jsonResponse({
        update_available: false,
        message: "You are running the latest version",
      });
    }

    const latestUpdate = updates[0];

    // Check if user should receive this update
    if (latestUpdate.build_number <= current_build_number) {
      return jsonResponse({
        update_available: false,
        message: "You are running the latest version",
      });
    }

    // Check version constraints
    if (latestUpdate.min_app_version && compareVersions(current_version, latestUpdate.min_app_version) < 0) {
      return jsonResponse({
        update_available: false,
        message: "Update not available for your current version",
      });
    }

    if (latestUpdate.max_app_version && compareVersions(current_version, latestUpdate.max_app_version) > 0) {
      return jsonResponse({
        update_available: false,
        message: "Update not compatible with your version",
      });
    }

    // Check rollout percentage
    const shouldRollout = Math.random() * 100 < latestUpdate.rollout_percentage;
    if (!shouldRollout && !latestUpdate.is_mandatory) {
      return jsonResponse({
        update_available: false,
        message: "Update not yet available in your region",
      });
    }

    return jsonResponse({
      update_available: true,
      is_mandatory: latestUpdate.is_mandatory,
      version: latestUpdate.version,
      build_number: latestUpdate.build_number,
      release_type: latestUpdate.release_type,
      description: latestUpdate.description,
      changelog: latestUpdate.changelog,
      download_url: latestUpdate.download_url,
      file_size_bytes: latestUpdate.file_size_bytes,
      file_hash: latestUpdate.file_hash,
    });
  } catch (error) {
    console.error("Unexpected error:", error);
    return jsonResponse(
      { error: "An unexpected error occurred", update_available: false },
      500
    );
  }
});

function compareVersions(v1: string, v2: string): number {
  const parts1 = v1.split(".").map(Number);
  const parts2 = v2.split(".").map(Number);

  for (let i = 0; i < Math.max(parts1.length, parts2.length); i++) {
    const part1 = parts1[i] || 0;
    const part2 = parts2[i] || 0;

    if (part1 < part2) return -1;
    if (part1 > part2) return 1;
  }

  return 0;
}
