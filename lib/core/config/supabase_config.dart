class SupabaseConfig {
  SupabaseConfig._();

  // TODO: replace placeholders with values from your Supabase project
  // Dashboard: https://supabase.com/dashboard → Project Settings → API
  // anon key is safe to ship in client — RLS does enforcement.
  static const String url = 'https://YOUR-PROJECT.supabase.co';
  static const String anonKey = 'YOUR_ANON_KEY';

  static const String bucketPosts = 'posts';
  static const String bucketPortfolio = 'portfolio';
  static const String bucketTmp = 'tmp';
}
