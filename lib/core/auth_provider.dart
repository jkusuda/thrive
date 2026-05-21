import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _kHasSignedIn = 'has_signed_in';

/// Custom URL scheme used as the OAuth redirect target on mobile platforms.
/// Must match the intent filter in android/app/src/main/AndroidManifest.xml
/// and the "Additional Redirect URLs" list in the Supabase dashboard.
const _mobileOAuthRedirect = 'app.thrive.oauth://login-callback/';

class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _isLoading = true;
  bool _isSigningIn = false;
  bool _hasSignedIn = false;

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isSigningIn => _isSigningIn;
  bool get hasSignedIn => _hasSignedIn;

  SupabaseClient get _supabase => Supabase.instance.client;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _hasSignedIn = prefs.getBool(_kHasSignedIn) ?? false;
    _user = _supabase.auth.currentUser;

    // After the OAuth redirect Supabase restores the session on reload —
    // sync the hasSignedIn flag if it hasn't been written yet.
    if (_user != null && !_hasSignedIn) {
      _hasSignedIn = true;
      await prefs.setBool(_kHasSignedIn, true);
    }

    _supabase.auth.onAuthStateChange.listen((data) async {
      _user = data.session?.user;
      if (_user != null && !_hasSignedIn) {
        _hasSignedIn = true;
        await prefs.setBool(_kHasSignedIn, true);
      }
      notifyListeners();
    });

    _isLoading = false;
    notifyListeners();
  }

  Future<void> signInWithGoogle() async {
    _isSigningIn = true;
    notifyListeners();

    try {
      // On web, redirect back to this origin (e.g. http://localhost:8080).
      // On mobile, redirect to a custom URL scheme that AndroidManifest.xml
      // (and the iOS Info.plist when we get there) intercepts and routes
      // back into the running app via supabase_flutter's deep-link handler.
      await _supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? Uri.base.origin : _mobileOAuthRedirect,
      );
    } finally {
      _isSigningIn = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
    notifyListeners();
  }

  Future<void> startFresh() async {
    await _supabase.auth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kHasSignedIn, false);
    _hasSignedIn = false;
    notifyListeners();
  }
}
