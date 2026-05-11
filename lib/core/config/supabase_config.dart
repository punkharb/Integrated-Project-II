class SupabaseConfig {
  SupabaseConfig._();

  // TODO: replace placeholders with values from your Supabase project
  // Dashboard: https://supabase.com/dashboard → Project Settings → API
  // anon key is safe to ship in client — RLS does enforcement.
  static const String url = 'https://ocyoevgeawjelaxlqhmm.supabase.co';
  static const String anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9jeW9ldmdlYXdqZWxheGxxaG1tIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzg0ODM2NDYsImV4cCI6MjA5NDA1OTY0Nn0.iTOWV4CVp4WcgDLraNwVZnMBE8C0IqeYNGiUm8u8zr8';

  // Single public bucket. Path prefixes separate post photos from portfolio:
  //   photo/posts/{postId}/{idx}.jpg
  //   photo/portfolio/{uid}/{id}.jpg
  //   photo/tmp/{uid}/{file}.jpg
  static const String bucketPhoto = 'photo';
  static const String prefixPosts = 'posts';
  static const String prefixPortfolio = 'portfolio';
  static const String prefixTmp = 'tmp';
}
