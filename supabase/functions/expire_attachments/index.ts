import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

type ExpirableAttachment = {
  id: string;
  bucket_name: string;
  storage_path: string;
};

const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

if (!supabaseUrl || !serviceRoleKey) {
  console.error("Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY");
}

const supabase = createClient(supabaseUrl, serviceRoleKey, {
  auth: { persistSession: false },
});

Deno.serve(async () => {
  const nowIso = new Date().toISOString();

  const { data, error } = await supabase
    .from("attachments")
    .select("id,bucket_name,storage_path")
    .eq("availability_status", "available")
    .lte("expires_at", nowIso)
    .limit(100);

  if (error) {
    return new Response(
      JSON.stringify({ ok: false, stage: "select", error: error.message }),
      { status: 500, headers: { "Content-Type": "application/json" } },
    );
  }

  const attachments = (data ?? []) as ExpirableAttachment[];
  const results: Array<{ id: string; deleted: boolean; reason?: string }> = [];

  for (const attachment of attachments) {
    const { error: storageError } = await supabase.storage
      .from(attachment.bucket_name)
      .remove([attachment.storage_path]);

    if (storageError) {
      results.push({
        id: attachment.id,
        deleted: false,
        reason: storageError.message,
      });
      continue;
    }

    const { error: updateError } = await supabase
      .from("attachments")
      .update({
        availability_status: "expired",
        expired_at: nowIso,
      })
      .eq("id", attachment.id);

    if (updateError) {
      results.push({
        id: attachment.id,
        deleted: false,
        reason: updateError.message,
      });
      continue;
    }

    results.push({ id: attachment.id, deleted: true });
  }

  return new Response(
    JSON.stringify({
      ok: true,
      processedAt: nowIso,
      scanned: attachments.length,
      results,
    }),
    { headers: { "Content-Type": "application/json" } },
  );
});
