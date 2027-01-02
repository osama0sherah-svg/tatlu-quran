import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY } from "./config.js";

const supabase = createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY);
const $ = (id) => document.getElementById(id);
const loginView = $("loginView");
const dashboardView = $("dashboardView");
let activeRole = null;

const roleViews = {
  owner: ["stats", "users", "reciters", "announcements", "settings", "audit"],
  admin: ["stats", "users", "reciters", "announcements", "settings", "audit"],
  app_manager: ["stats", "users", "reciters", "announcements", "settings", "audit"],
  content_manager: ["stats", "reciters", "announcements"],
  support: ["stats", "users"],
  auditor: ["stats", "audit"],
};
const canView = (name) => (roleViews[activeRole] || []).includes(name);

function message(text, isError = false) {
  $("appMessage").textContent = text;
  $("appMessage").style.color = isError ? "#a33b45" : "#23704e";
}
function loginMessage(text) {
  $("loginMessage").textContent = text;
}

function setView(name) {
  if (!canView(name)) return message("لا تملك صلاحية فتح هذا القسم.", true);
  document.querySelectorAll(".view").forEach((node) => {
    node.hidden = node.id !== "view-" + name;
  });
  document.querySelectorAll(".nav-item").forEach((node) => {
    node.classList.toggle("active", node.dataset.view === name);
  });
  const titles = {
    stats: "نظرة عامة",
    users: "المستخدمون",
    reciters: "القراء والتلاوات",
    announcements: "الإشعارات والإعلانات",
    settings: "إعدادات التطبيق",
    audit: "سجل التدقيق",
  };
  $("viewTitle").textContent = titles[name] || "لوحة الإدارة";
  if (name === "stats") loadStats();
  if (name === "users") loadUsers();
  if (name === "reciters") loadReciters();
  if (name === "announcements") loadAnnouncements();
  if (name === "settings") loadSettings();
  if (name === "audit") loadAudit();
}

async function enterDashboard(session) {
  const user = session && session.user;
  if (!user) return showLogin();
  const role = user.app_metadata?.role;
  if (!roleViews[role]) {
    await supabase.auth.signOut();
    showLogin();
    loginMessage("هذا الحساب لا يملك صلاحية إدارة تَتْلُو.");
    return;
  }
  activeRole = role;
  document.querySelectorAll(".nav-item").forEach((button) => {
    button.hidden = !canView(button.dataset.view);
  });
  loginView.hidden = true;
  dashboardView.hidden = false;
  $("adminEmail").textContent = (user.email || "") + " · " + role;
  setView("stats");
}

function showLogin() {
  activeRole = null;
  dashboardView.hidden = true;
  loginView.hidden = false;
}

$("loginForm").addEventListener("submit", async (event) => {
  event.preventDefault();
  loginMessage("جارٍ التحقق من بيانات الدخول...");
  const result = await supabase.auth.signInWithPassword({
    email: $("email").value.trim(),
    password: $("password").value,
  });
  if (result.error) return loginMessage(result.error.message);
  await enterDashboard(result.data.session);
});

$("logoutButton").addEventListener("click", async () => {
  await supabase.auth.signOut();
  showLogin();
});

document.querySelectorAll(".nav-item").forEach((button) => {
  button.addEventListener("click", () => setView(button.dataset.view));
});

async function loadStats() {
  try {
    const result = await supabase.rpc("get_tatlu_admin_stats");
    if (result.error) throw result.error;
    const stats = result.data || {};
    $("statUsers").textContent = Number(stats.users || 0).toLocaleString("ar");
    $("statNotes").textContent = Number(stats.notes || 0).toLocaleString("ar");
    $("statFavorites").textContent = Number(stats.favorites || 0).toLocaleString("ar");
    $("statBookmarks").textContent = Number(stats.bookmarks || 0).toLocaleString("ar");
    message("تم تحديث الإحصاءات.");
  } catch (error) {
    message("تعذر تحميل الإحصاءات: " + error.message, true);
  }
}

const roleLabels = {
  user: "مستخدم",
  owner: "مالك النظام",
  admin: "مدير",
  app_manager: "مدير التطبيق",
  content_manager: "مدير المحتوى",
  support: "الدعم",
  auditor: "مراقب",
};

async function loadUsers() {
  const body = $("usersTable");
  body.innerHTML = "<tr><td colspan='6'>جارٍ تحميل الحسابات...</td></tr>";
  const { data, error } = await supabase.functions.invoke("admin-users", {
    body: { action: "list", page: 1 },
  });
  if (error || data?.error) {
    body.innerHTML = "";
    return message("تعذر تحميل الحسابات. تأكد من نشر وظيفة admin-users وتطبيق إعداداتها: " +
      (data?.error || error?.message || "خطأ غير معروف"), true);
  }
  const users = data?.users || [];
  body.innerHTML = users.length ? users.map((user) => {
    const suspended = user.banned_until && new Date(user.banned_until) > new Date();
    const statusLabel = suspended ? "موقوف" : "نشط";
    const statusClass = suspended ? "off" : "";
    const statusButton = ["owner", "admin"].includes(activeRole)
      ? "<button class='secondary-button' data-user-status='" +
        escapeHtml(user.id) + "' data-next-status='" + (suspended ? "active" : "suspended") +
        "'>" + (suspended ? "إعادة التفعيل" : "إيقاف الحساب") + "</button>"
      : "";
    const roleControl = activeRole === "owner" && user.role !== "owner"
      ? "<select data-user-role='" + escapeHtml(user.id) + "' aria-label='صلاحية الحساب'>" +
        ["user","admin","app_manager","content_manager","support","auditor"].map((role) =>
          "<option value='" + role + "'" + (user.role === role ? " selected" : "") + ">" +
          roleLabels[role] + "</option>").join("") + "</select>"
      : escapeHtml(roleLabels[user.role] || "مستخدم");
    if (user.profile_only) {
      return "<tr><td>" + escapeHtml(user.display_name || "بدون اسم") +
        "</td><td>—</td><td>ملف مستخدم</td><td>—</td><td>" +
        formatDate(user.created_at) + "</td><td>عرض أساسي فقط</td></tr>";
    }
    return "<tr><td>" + escapeHtml(user.display_name || "بدون اسم") +
      "<br><small dir='ltr'>" + escapeHtml(user.email || "—") + "</small></td>" +
      "<td dir='ltr'>" + escapeHtml(user.id) + "</td><td>" +
      escapeHtml(roleLabels[user.role] || "مستخدم") + "</td><td><span class='status " +
      statusClass + "'>" + statusLabel + "</span></td><td>" +
      formatDate(user.created_at) + "</td><td>" + statusButton +
      (activeRole === "owner" && user.role !== "owner" ? "<div class='role-editor'>" + roleControl + "</div>" : "") +
      "</td></tr>";
  }).join("") : "<tr><td colspan='6'>لا توجد حسابات مسجلة.</td></tr>";

  body.querySelectorAll("[data-user-status]").forEach((button) => {
    button.addEventListener("click", async () => {
      const nextStatus = button.dataset.nextStatus;
      const promptText = nextStatus === "suspended"
        ? "هل تريد إيقاف هذا الحساب ومنعه من تسجيل الدخول؟"
        : "هل تريد إعادة تفعيل هذا الحساب؟";
      if (!confirm(promptText)) return;
      button.disabled = true;
      const result = await supabase.functions.invoke("admin-users", {
        body: { action: "set_status", user_id: button.dataset.userStatus, status: nextStatus },
      });
      if (result.error || result.data?.error) {
        button.disabled = false;
        return message("تعذر تحديث حالة الحساب: " +
          (result.data?.error || result.error?.message || "خطأ غير معروف"), true);
      }
      message(nextStatus === "suspended" ? "تم إيقاف الحساب." : "تمت إعادة تفعيل الحساب.");
      await loadUsers();
    });
  });

  body.querySelectorAll("[data-user-role]").forEach((select) => {
    select.addEventListener("change", async () => {
      const nextRole = select.value;
      if (!confirm("تأكيد تغيير صلاحية هذا الحساب إلى: " + (roleLabels[nextRole] || nextRole) + "؟")) {
        await loadUsers();
        return;
      }
      select.disabled = true;
      const result = await supabase.functions.invoke("admin-users", {
        body: { action: "set_role", user_id: select.dataset.userRole, role: nextRole },
      });
      if (result.error || result.data?.error) {
        message("تعذر تغيير الصلاحية: " +
          (result.data?.error || result.error?.message || "خطأ غير معروف"), true);
        await loadUsers();
        return;
      }
      message("تم تحديث صلاحية الحساب.");
      await loadUsers();
    });
  });
}

async function loadReciters() {
  const body = $("recitersTable");
  body.innerHTML = "<tr><td colspan='4'>جارٍ التحميل...</td></tr>";
  const result = await supabase.from("reciters").select("*").order("name");
  if (result.error) {
    body.innerHTML = "";
    return message("تعذر تحميل القراء: " + result.error.message, true);
  }
  body.innerHTML = result.data.length ? result.data.map((item) =>
    "<tr><td>" + escapeHtml(item.name) + "</td><td>" +
    escapeHtml(item.rewayah || "—") + "</td><td><span class='status " +
    (item.enabled ? "" : "off") + "'>" + (item.enabled ? "مفعّل" : "متوقف") +
    "</span></td><td><button class='secondary-button' data-delete-reciter='" +
    escapeHtml(item.id) + "'>حذف</button></td></tr>"
  ).join("") : "<tr><td colspan='4'>لا توجد بيانات قراء مدارة من اللوحة.</td></tr>";
  body.querySelectorAll("[data-delete-reciter]").forEach((button) => {
    button.addEventListener("click", async () => {
      if (!confirm("هل تريد حذف بيانات هذا القارئ من كتالوج التطبيق؟")) return;
      const deleted = await supabase.from("reciters").delete().eq("id", button.dataset.deleteReciter);
      if (deleted.error) return message(deleted.error.message, true);
      await loadReciters();
    });
  });
}

$("reciterForm").addEventListener("submit", async (event) => {
  event.preventDefault();
  const rawSurahs = $("reciterSurahs").value.trim();
  const surahList = rawSurahs ? [...new Set(rawSurahs.split(",").map((x) => Number(x.trim())))] : [];
  if (surahList.some((n) => !Number.isInteger(n) || n < 1 || n > 114)) {
    return message("أرقام السور يجب أن تكون بين 1 و114.", true);
  }
  const row = {
    id: $("reciterId").value.trim(),
    name: $("reciterName").value.trim(),
    rewayah: $("reciterRewayah").value.trim(),
    server_url: $("reciterServer").value.trim(),
    file_pattern: $("reciterPattern").value.trim() || "{base}{surah}.mp3",
    surah_list: surahList,
    enabled: $("reciterEnabled").checked,
    updated_at: new Date().toISOString(),
  };
  const saved = await supabase.from("reciters").upsert(row);
  if (saved.error) return message("تعذر حفظ القارئ: " + saved.error.message, true);
  $("reciterForm").reset();
  $("reciterPattern").value = "{base}{surah}.mp3";
  $("reciterEnabled").checked = true;
  message("تم حفظ بيانات القارئ.");
  await loadReciters();
});

async function loadAnnouncements() {
  const host = $("announcementsList");
  host.textContent = "جارٍ التحميل...";
  const result = await supabase.from("announcements").select("*").order("created_at", { ascending: false });
  if (result.error) return message("تعذر تحميل الإشعارات: " + result.error.message, true);
  host.innerHTML = result.data.length ? result.data.map((item) =>
    "<article class='list-row'><div><strong>" + escapeHtml(item.title) +
    "</strong><p>" + escapeHtml(item.body) + "</p><span class='status " +
    (item.enabled ? "" : "off") + "'>" + (item.enabled ? "منشور" : "مسودة / متوقف") +
    "</span></div><div class='row-actions'><button class='secondary-button' data-toggle-announcement='" +
    escapeHtml(item.id) + "' data-enabled='" + item.enabled + "'>" + (item.enabled ? "إيقاف" : "نشر") +
    "</button><button class='secondary-button' data-delete-announcement='" + escapeHtml(item.id) +
    "'>حذف</button></div></article>"
  ).join("") : "<p class='muted'>لا توجد إشعارات.</p>";
  host.querySelectorAll("[data-toggle-announcement]").forEach((button) => {
    button.addEventListener("click", async () => {
      const updated = await supabase.from("announcements")
        .update({ enabled: button.dataset.enabled !== "true", updated_at: new Date().toISOString() })
        .eq("id", button.dataset.toggleAnnouncement);
      if (updated.error) return message(updated.error.message, true);
      await loadAnnouncements();
    });
  });
  host.querySelectorAll("[data-delete-announcement]").forEach((button) => {
    button.addEventListener("click", async () => {
      if (!confirm("هل تريد حذف هذا الإشعار نهائيًا؟")) return;
      const deleted = await supabase.from("announcements")
        .delete().eq("id", button.dataset.deleteAnnouncement);
      if (deleted.error) return message(deleted.error.message, true);
      message("تم حذف الإشعار.");
      await loadAnnouncements();
    });
  });
}

$("announcementForm").addEventListener("submit", async (event) => {
  event.preventDefault();
  const result = await supabase.from("announcements").insert({
    title: $("announcementTitle").value.trim(),
    body: $("announcementBody").value.trim(),
    enabled: $("announcementEnabled").checked,
  });
  if (result.error) return message("تعذر حفظ الإشعار: " + result.error.message, true);
  $("announcementForm").reset();
  message("تم حفظ الإشعار.");
  await loadAnnouncements();
});

const RELEASE_SETTING_KEY = "tatlu_update_policy";

async function loadReleaseSettings() {
  const status = $("releaseStatus");
  status.textContent = "جارٍ تحميل بيانات الإصدار...";
  const result = await supabase.from("app_settings")
    .select("value,is_public").eq("key", RELEASE_SETTING_KEY).maybeSingle();
  if (result.error) {
    status.textContent = "تعذر تحميل بيانات الإصدار: " + result.error.message;
    return;
  }
  const value = result.data?.value || {};
  $("releaseVersion").value = value.latest_version || "0.3.0+1";
  $("releaseMinimum").value = value.minimum_supported_version || "0.3.0+1";
  $("releaseUrl").value = value.download_url || "";
  $("releaseNotes").value = value.release_notes || "";
  $("releaseMandatory").checked = Boolean(value.force_update);
  $("releasePublished").checked = result.data?.is_public ?? true;
  status.textContent = result.data ? "تم تحميل إعدادات الإصدار الحالية." : "لم تُنشر بيانات إصدار بعد.";
}

$("releaseForm").addEventListener("submit", async (event) => {
  event.preventDefault();
  const latest = $("releaseVersion").value.trim();
  const minimum = $("releaseMinimum").value.trim();
  const url = $("releaseUrl").value.trim();
  const versionPattern = /^\\d+\\.\\d+\\.\\d+(?:\\+\\d+)?$/;
  if (!versionPattern.test(latest) || !versionPattern.test(minimum)) {
    return message("صيغة الإصدار يجب أن تكون مثل 0.3.1+2.", true);
  }
  if (url) {
    try {
      const parsed = new URL(url);
      if (parsed.protocol !== "https:") throw new Error("HTTPS required");
    } catch (_) {
      return message("رابط التحميل يجب أن يكون رابط HTTPS صالحًا.", true);
    }
  }
  const value = {
    latest_version: latest,
    minimum_supported_version: minimum,
    download_url: url,
    release_notes: $("releaseNotes").value.trim(),
    force_update: $("releaseMandatory").checked,
    published_at: new Date().toISOString(),
  };
  const saved = await supabase.from("app_settings").upsert({
    key: RELEASE_SETTING_KEY,
    value,
    is_public: $("releasePublished").checked,
    updated_at: new Date().toISOString(),
  });
  if (saved.error) return message("تعذر حفظ إعدادات الإصدار: " + saved.error.message, true);
  message("تم حفظ إعدادات الإصدار.");
  $("releaseStatus").textContent = "آخر تحديث: " + new Date().toLocaleString("ar");
  await loadSettings();
});

async function loadSettings() {
  await loadReleaseSettings();
  const host = $("settingsList");
  host.textContent = "جارٍ التحميل...";
  const result = await supabase.from("app_settings").select("*").order("key");
  if (result.error) return message("تعذر تحميل الإعدادات: " + result.error.message, true);
  host.innerHTML = result.data.length ? result.data.map((item) =>
    "<article class='list-row'><div><strong>" + escapeHtml(item.key) +
    "</strong><p><code>" + escapeHtml(JSON.stringify(item.value)) +
    "</code></p></div><span class='status " + (item.is_public ? "" : "off") +
    "'>" + (item.is_public ? "عام" : "إداري") + "</span></article>"
  ).join("") : "<p class='muted'>لا توجد إعدادات مخصصة.</p>";
}

$("settingForm").addEventListener("submit", async (event) => {
  event.preventDefault();
  let value;
  try { value = JSON.parse($("settingValue").value); }
  catch (_) { return message("قيمة الإعداد ليست JSON صالحًا.", true); }
  const result = await supabase.from("app_settings").upsert({
    key: $("settingKey").value.trim(),
    value,
    is_public: $("settingPublic").checked,
    updated_at: new Date().toISOString(),
  });
  if (result.error) return message("تعذر حفظ الإعداد: " + result.error.message, true);
  $("settingForm").reset();
  $("settingValue").value = "{}";
  message("تم حفظ الإعداد.");
  await loadSettings();
});


async function loadAudit() {
  const body = $("auditTable");
  body.innerHTML = "<tr><td colspan='5'>جارٍ التحميل...</td></tr>";
  const result = await supabase.from("admin_audit_log")
    .select("id,action,entity_type,entity_id,admin_id,created_at")
    .order("created_at", { ascending: false }).limit(200);
  if (result.error) {
    body.innerHTML = "";
    return message("تعذر تحميل سجل التدقيق: " + result.error.message, true);
  }
  body.innerHTML = result.data.length ? result.data.map((item) =>
    "<tr><td>" + escapeHtml(item.action) + "</td><td>" +
    escapeHtml(item.entity_type) + "</td><td>" +
    escapeHtml(item.entity_id || "—") + "</td><td dir='ltr'>" +
    escapeHtml(item.admin_id || "—") + "</td><td>" +
    formatDate(item.created_at) + "</td></tr>"
  ).join("") : "<tr><td colspan='5'>لا توجد أحداث مسجلة بعد.</td></tr>";
}

$("refreshUsers").addEventListener("click", loadUsers);
$("refreshReciters").addEventListener("click", loadReciters);
$("refreshAudit").addEventListener("click", loadAudit);

function escapeHtml(value) {
  return String(value).replace(/[&<>"']/g, (char) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
  })[char]);
}
function formatDate(value) {
  return value ? new Date(value).toLocaleDateString("ar") : "—";
}

const sessionResult = await supabase.auth.getSession();
if (sessionResult.data.session) await enterDashboard(sessionResult.data.session);
supabase.auth.onAuthStateChange((_event, session) => {
  if (session) void enterDashboard(session);
  else showLogin();
});
