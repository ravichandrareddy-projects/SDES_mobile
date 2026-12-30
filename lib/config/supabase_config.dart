/// Single Supabase configuration for SDOES Companion (Android / iOS).
///
/// Paste your Supabase Project URL and public Anon Key here once created.
/// Never put your `service_role` key inside mobile/client apps.
class SDESSupabaseConfig {
  static const String url = '';
  static const String anonKey = '';

  static const String websiteLoginUrl = 'https://sdes-website.vercel.app/login';

  static bool get isConfigured =>
      url.startsWith('https://') && anonKey.trim().length > 20;
}
