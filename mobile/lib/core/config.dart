bool validConfig(String url, String key) =>
    RegExp(r'^https://[a-z0-9]{20}\.supabase\.co$').hasMatch(url) &&
    RegExp(r'^sb_publishable_[a-zA-Z0-9_-]{12,}$').hasMatch(key);
