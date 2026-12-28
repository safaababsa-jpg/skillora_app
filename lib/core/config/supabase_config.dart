/// إعدادات Supabase (ضعي مفتاح publishable / anon فقط، أبداً service_role).
/// بدون مفاتيح يشتغل التطبيق بالوضع التجريبي.
class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ztdcmrixjfrqmagixxlp.supabase.co',
  );
  static const anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_8q-wWyDpsKuUoGOoQc7LtQ_N_f3HgKX',
  );

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}