
/// إعدادات Supabase. المفاتيح تُمرَّر عند التشغيل ولا تُكتب في الكود:
///
/// flutter run -d chrome \
///   --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=eyJ...
///

/// بدون المفاتيح يشتغل التطبيق بالوضع 
/// التجريبي (Mock) كما كان.
static const url = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://ztdcmrixjfrqmagixxlp.supabase.co',
);
static const anonKey = String.fromEnvironment(
  'sb_publishable_8q-wWyDpsKuUoGOoQc7LtQ_N_f3HgKX',
  defaultValue: 'eyJ...',
);