import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config.dart';

class SupabaseClientManager {
  // Initialize Supabase connection
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
  }

  // Access Supabase client
  static SupabaseClient get client => Supabase.instance.client;
}