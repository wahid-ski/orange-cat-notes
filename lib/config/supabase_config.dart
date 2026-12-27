/// Supabase project configuration for real-time couple sync.
///
/// Defaults point to the app's Supabase project and use the **publishable**
/// client key (safe to embed in the Android app; never use a secret/service_role
/// key here). Values can be overridden at build time via `--dart-define`.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://wjbwkznrgnnxnjpoklmt.supabase.co',
  );

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_qXgIhPeVEDahsgKwSSpuLQ_JGf82ieK',
  );

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}
