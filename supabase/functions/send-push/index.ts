// Skillora: ترسل إشعار الهاتف عند إضافة سطر في جدول notifications
import { createClient } from "npm:@supabase/supabase-js@2";
import { JWT } from "npm:google-auth-library@9";

const texts: Record<string, Record<string, [string, string]>> = {
  ar: {
    new_lesson: ["درس جديد", "تمت إضافة محاضرة جديدة إلى دورة {c}"],
    new_student: ["مشترك جديد", "طالب جديد اشترك في دورة {c}"],
    verification_approved: ["تم قبول توثيقك", "يمكنك الآن نشر دوراتك"],
    verification_rejected: ["تم رفض التوثيق", "افتحي التطبيق لمعرفة السبب"],
    payout_paid: ["تم دفع أرباحك", "تم تحويل {a} دج"],
    payout_rejected: ["رفض طلب السحب", "رجع مبلغ {a} دج إلى رصيدك"],
  },
  en: {
    new_lesson: ["New lesson", "A new lesson was added to {c}"],
    new_student: ["New student", "A new student joined {c}"],
    verification_approved: ["Verification approved", "You can now publish your courses"],
    verification_rejected: ["Verification rejected", "Open the app to see the reason"],
    payout_paid: ["Payout sent", "{a} DZD has been transferred"],
    payout_rejected: ["Payout rejected", "{a} DZD returned to your balance"],
  },
  fr: {
    new_lesson: ["Nouvelle leçon", "Une nouvelle leçon dans {c}"],
    new_student: ["Nouvel inscrit", "Un étudiant a rejoint {c}"],
    verification_approved: ["Vérification acceptée", "Vous pouvez publier vos cours"],
    verification_rejected: ["Vérification refusée", "Ouvrez l’application pour voir le motif"],
    payout_paid: ["Retrait payé", "{a} DA ont été virés"],
    payout_rejected: ["Retrait refusé", "{a} DA sont revenus sur votre solde"],
  },
};

Deno.serve(async (req) => {
  // فقط الـ webhook الذي يعرف السر
  const secret = Deno.env.get("PUSH_SECRET");
  if (!secret || req.headers.get("x-push-secret") !== secret) {
    return new Response("unauthorized", { status: 401 });
  }

  const { record } = await req.json();
  const db = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const { data: devices, error } = await db
    .from("device_tokens")
    .select("token, lang")
    .eq("user_id", record.user_id);
  if (error) return new Response(error.message, { status: 500 });
  if (!devices?.length) return new Response("no devices");

  const account = JSON.parse(Deno.env.get("FIREBASE_SERVICE_ACCOUNT")!);
  const auth = new JWT({
    email: account.client_email,
    key: account.private_key,
    scopes: ["https://www.googleapis.com/auth/firebase.messaging"],
  });
  const { token: accessToken } = await auth.getAccessToken();

  const data = record.data ?? {};
  const route = record.type === "new_lesson"
    ? `/course/${data.course_id}`
    : record.type.startsWith("verification_")
    ? "/teacher/verify"
    : "/teacher/notifications";

  for (const device of devices) {
    const pair = (texts[device.lang] ?? texts.ar)[record.type];
    if (!pair) continue;
    const [title, body] = pair.map((t) =>
      t.replace("{c}", data.course ?? "").replace("{a}", String(data.amount ?? ""))
    );
    const res = await fetch(
      `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${accessToken}`,
        },
        body: JSON.stringify({
          message: {
            token: device.token,
            notification: { title, body },
            data: { route },
          },
        }),
      },
    );
    // جهاز لم يعد صالحاً: نحذفه
    if (res.status === 404) {
      await db.from("device_tokens").delete().eq("token", device.token);
    } else if (!res.ok) {
      console.error(res.status, await res.text());
    }
  }
  return new Response("ok");
});