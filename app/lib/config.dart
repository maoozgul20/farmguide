/// Server address. Set at build time:  flutter build apk --dart-define=API_BASE=https://your-app.up.railway.app
const String apiBase = String.fromEnvironment('API_BASE', defaultValue: '');

/// With no server address the app runs in DEMO mode (sample data, clearly labelled).
bool get demoMode => apiBase.isEmpty;
