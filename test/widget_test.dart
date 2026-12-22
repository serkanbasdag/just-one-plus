// ─────────────────────────────────────────────────────
// Just One+ — Public configuration test.
// ─────────────────────────────────────────────────────

import 'package:flutter_test/flutter_test.dart';
import 'package:just_one_plus/core/config/env_config.dart';

void main() {
  test('requires Supabase client configuration at build time', () {
    expect(() => EnvConfig.supabaseUrl, throwsException);
    expect(() => EnvConfig.supabaseAnonKey, throwsException);
  });
}
