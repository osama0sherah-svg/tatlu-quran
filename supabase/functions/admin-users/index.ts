import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const allowedRoles = ["admin", "app_manager", "content_manager", "support", "auditor"];

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  const respond = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), {
      status,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });

  if (req.method !== "POST") return respond({ error: "Method not allowed" }, 405);

  const url = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const authorization = req.headers.get("Authorization");
  if (!url || !anonKey || !serviceKey || !authorization) {
    return respond({ error: "Server configuration or authorization is missing." }, 500);
  }

  const userClient = createClient(url, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const token = authorization.replace(/^Bearer\s+/i, "");
  const { data: authData, error: authError } = await userClient.auth.getUser(token);
  if (authError || !authData.user) return respond({ error: "Unauthorized" }, 401);

  const caller = authData.user;
  const callerRole = caller.app_metadata?.role;
  const canReadAccounts = ["owner", "admin", "app_manager", "support"].includes(callerRole);
  if (!canReadAccounts) {
    return respond({ error: "Insufficient permissions." }, 403);
  }

  const admin = createClient(url, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  try {
    const payload = await req.json();
    const action = payload?.action;

    if (action === "list") {
      const page = Math.max(1, Math.min(1000, Number(payload.page) || 1));
      if (["owner", "admin"].includes(callerRole)) {
        const { data, error } = await admin.auth.admin.listUsers({ page, perPage: 100 });
        if (error) throw error;
        const ids = data.users.map((u) => u.id);
        const { data: profiles, error: profileError } = ids.length
          ? await admin.from("profiles").select("id,display_name,created_at").in("id", ids)
          : { data: [], error: null };
        if (profileError) throw profileError;
        const profileMap = new Map((profiles || []).map((p) => [p.id, p]));
        const users = data.users.map((u) => {
          const profile = profileMap.get(u.id);
          return {
            id: u.id,
            email: u.email ?? "",
            display_name: profile?.display_name ?? u.user_metadata?.full_name ?? "",
            created_at: u.created_at,
            last_sign_in_at: u.last_sign_in_at ?? null,
            role: u.app_metadata?.role ?? "user",
            banned_until: u.banned_until ?? null,
            email_confirmed: Boolean(u.email_confirmed_at),
          };
        });
        return respond({ users, page, has_more: data.users.length === 100 });
      }

      // app_manager/support may read basic profiles only, never Auth emails,
      // account status, sign-in metadata, or administrator role assignments.
      const from = (page - 1) * 100;
      const { data: profiles, error } = await admin
        .from("profiles")
        .select("id,display_name,created_at")
        .order("created_at", { ascending: false })
        .range(from, from + 99);
      if (error) throw error;
      const users = (profiles || []).map((profile) => {
        const displayName = String(profile.display_name ?? "").trim();
        // A display name is user-editable; never let an email-shaped value
        // become a side channel for exposing Auth email addresses to support.
        const safeDisplayName = /^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$/.test(displayName)
          ? "مستخدم تَتْلُو"
          : displayName;
        return {
          id: profile.id,
          display_name: safeDisplayName,
          created_at: profile.created_at,
          profile_only: true,
        };
      });
      return respond({ users, page, has_more: users.length === 100 });
    }

    if (!["owner", "admin"].includes(callerRole)) {
      return respond({ error: "إدارة حالة الحسابات والصلاحيات غير متاحة لهذا الدور." }, 403);
    }

    const userId = String(payload?.user_id || "");
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(userId)) {
      return respond({ error: "Invalid user ID." }, 400);
    }
    if (userId === caller.id) return respond({ error: "لا يمكن تعديل حالة حسابك من هذه الشاشة." }, 400);

    const { data: targetData, error: targetError } = await admin.auth.admin.getUserById(userId);
    if (targetError || !targetData.user) return respond({ error: "User not found." }, 404);
    const target = targetData.user;
    const targetRole = target.app_metadata?.role ?? "user";

    if (callerRole === "admin" && ["owner", "admin"].includes(targetRole)) {
      return respond({ error: "لا يمكن للمدير تعديل حساب مالك النظام أو حساب مدير آخر." }, 403);
    }

    if (action === "set_status") {
      const status = payload.status;
      if (!["active", "suspended"].includes(status)) return respond({ error: "Invalid status." }, 400);
      const { data, error } = await admin.auth.admin.updateUserById(userId, {
        ban_duration: status === "suspended" ? "876000h" : "none",
      });
      if (error) throw error;
      await admin.from("admin_audit_log").insert({
        admin_id: caller.id,
        action: status === "suspended" ? "suspend" : "activate",
        entity_type: "auth_user",
        entity_id: userId,
        details: { source: "admin_console", previous_role: targetRole },
      });
      return respond({ success: true, banned_until: data.user.banned_until ?? null });
    }

    if (action === "set_role") {
      if (callerRole !== "owner") return respond({ error: "تغيير صلاحيات المشرفين متاح لمالك النظام فقط." }, 403);
      const role = String(payload.role || "");
      if (role !== "user" && !allowedRoles.includes(role)) {
        return respond({ error: "Invalid role." }, 400);
      }
      if (targetRole === "owner") return respond({ error: "لا يمكن تغيير دور مالك النظام من هذه الواجهة." }, 403);
      const appMetadata = { ...(target.app_metadata || {}) };
      if (role === "user") delete appMetadata.role;
      else appMetadata.role = role;
      const { error } = await admin.auth.admin.updateUserById(userId, { app_metadata: appMetadata });
      if (error) throw error;
      await admin.from("admin_audit_log").insert({
        admin_id: caller.id,
        action: "role_change",
        entity_type: "auth_user",
        entity_id: userId,
        details: { source: "admin_console", from: targetRole, to: role },
      });
      return respond({ success: true, role });
    }

    return respond({ error: "Unknown action." }, 400);
  } catch (error) {
    return respond({ error: error instanceof Error ? error.message : "Unexpected server error." }, 500);
  }
});
