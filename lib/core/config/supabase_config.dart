/// إعدادات Supabase. المفاتيح تُمرَّر عند التشغيل ولا تُكتب في الكود:
///
/// flutter run -d chrome \
///   --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=eyJ...
///
/// بدون المفاتيح يشتغل التطبيق بالوضع التجريبي (Mock) كما كان.
class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}