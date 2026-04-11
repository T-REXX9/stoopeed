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

function jsonResponse(data: unknown, status: number = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: corsHeaders,
  });
}

const admin = createClient(supabaseUrl, serviceRoleKey, {
  auth: { persistSession: false },
});

type SendContactRequestPayload = {
  recipient_id: string;
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed." }, 405);
  }

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) {
    return jsonResponse({ error: "Unauthorized" }, 401);
  }

  let payload: SendContactRequestPayload;
  try {
    payload = await req.json();
  } catch (_) {
    return jsonResponse({ error: "Invalid request payload." }, 400);
  }

  const { recipient_id } = payload;
  if (!recipient_id) {
    return jsonResponse(
      { error: "Missing required field: recipient_id" },
      400
    );
  }

  try {
    // Get sender from auth token
    const token = authHeader.replace("Bearer ", "");
    const {
      data: { user },
      error: authError,
    } = await admin.auth.getUser(token);

    if (authError || !user) {
      return jsonResponse({ error: "Unauthorized" }, 401);
    }

    const senderId = user.id;

    // Prevent self-contact
    if (senderId === recipient_id) {
      return jsonResponse(
        { error: "Cannot add yourself as a contact" },
        400
      );
    }

    // Check if recipient exists and is allowed to use the messenger
    const { data: recipient, error: recipientError } = await admin
      .from("profiles")
      .select("id, username, display_name, approval_status")
      .eq("id", recipient_id)
      .single();

    if (recipientError || !recipient) {
      return jsonResponse({ error: "Recipient not found" }, 404);
    }

    if (recipient.approval_status !== "approved") {
      return jsonResponse(
        { error: "That user is not approved for messaging yet" },
        403,
      );
    }

    // Get sender profile for notification
    const { data: sender } = await admin
      .from("profiles")
      .select("username, display_name")
      .eq("id", senderId)
      .single();

    // Find an existing direct chat shared by both users.
    const { data: senderMemberships, error: senderMembershipError } = await admin
      .from("chat_members")
      .select("chat_id")
      .eq("user_id", senderId);
    if (senderMembershipError) {
      console.error("Sender memberships lookup failed:", senderMembershipError);
      return jsonResponse({ error: "Unable to open chat right now" }, 500);
    }

    const { data: recipientMemberships, error: recipientMembershipError } =
      await admin
        .from("chat_members")
        .select("chat_id")
        .eq("user_id", recipient_id);
    if (recipientMembershipError) {
      console.error("Recipient memberships lookup failed:", recipientMembershipError);
      return jsonResponse({ error: "Unable to open chat right now" }, 500);
    }

    const senderChatIds = new Set((senderMemberships ?? []).map((row) => row.chat_id));
    const sharedChatIds = (recipientMemberships ?? [])
      .map((row) => row.chat_id)
      .filter((chatId) => senderChatIds.has(chatId));

    let chatId: string | undefined;
    if (sharedChatIds.length > 0) {
      const { data: directChat, error: directChatError } = await admin
        .from("chats")
        .select("id")
        .eq("chat_type", "direct")
        .in("id", sharedChatIds)
        .limit(1)
        .maybeSingle();

      if (directChatError) {
        console.error("Existing direct chat lookup failed:", directChatError);
        return jsonResponse({ error: "Unable to open chat right now" }, 500);
      }

      chatId = directChat?.id;
    }

    if (!chatId) {
      // Create new chat
      const { data: newChat, error: chatError } = await admin
        .from("chats")
        .insert({
          chat_type: "direct",
          created_by: senderId,
        })
        .select("id")
        .single();

      if (chatError) {
        console.error("Chat creation failed:", chatError);
        return jsonResponse(
          { error: "Failed to create contact relationship" },
          500
        );
      }

      chatId = newChat.id;

      // Add both users to chat
      const { error: membersError } = await admin
        .from("chat_members")
        .insert([
          { chat_id: chatId, user_id: senderId },
          { chat_id: chatId, user_id: recipient_id },
        ]);

      if (membersError) {
        console.error("Member insert failed:", membersError);
        return jsonResponse(
          { error: "Failed to add members to contact" },
          500
        );
      }

      chatId = newChat.id;
    }

    // Send notification to recipient
    const notificationMessage = `${sender?.display_name || "Someone"} added you as a contact`;

    const { error: notifError } = await admin
      .from("notifications")
      .insert({
        user_id: recipient_id,
        type: "contact_request",
        title: "New Contact",
        message: notificationMessage,
        related_user_id: senderId,
        data: { chat_id: chatId },
      });

    if (notifError) {
      console.error("Notification send failed:", notifError);
      // Don't fail the whole request if notification fails
    }

    return jsonResponse({
      success: true,
      chat_id: chatId,
      message: `Contact added. Chat created with ${recipient.username}`,
    });
  } catch (error) {
    console.error("Unexpected error:", error);
    return jsonResponse(
      { error: "An unexpected error occurred" },
      500
    );
  }
});
