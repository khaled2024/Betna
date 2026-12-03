/// Built-in keys shipped with the app so family installs work without typing keys.
///
/// Keep these empty in git. Put real keys in the app Settings, or pass them
/// with --dart-define. Typed keys in Settings still override these.
abstract final class BundledApiKeys {
  static const youtube = '';
  static const groq = '';
  static const gemini = '';
  static const cloudflareAccountId = '';
  static const cloudflareToken = '';
}
