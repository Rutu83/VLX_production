// lib/store/app_store.dart

import 'package:mobx/mobx.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/network/rest_api.dart';
import 'package:vlx_property/utils/constant.dart';

// This is a generated file. You MUST run the build_runner command after updating this file.
part 'app_store.g.dart';

class AppStore = _AppStore with _$AppStore;

abstract class _AppStore with Store {
  // --- Observables: State variables that the UI will react to ---

  @observable
  bool isLoading = false;

  @observable
  bool isLoggedIn = false;

  @observable
  bool hasSeenOnboarding =
      false; // Added for completeness from our previous discussion

  // Using nullable types is better for representing a "logged out" or "not yet loaded" state.
  @observable
  int? userId;

  @observable
  String? token;

  @observable
  String? name;

  @observable
  String? email;

  @observable
  String? number;

  @observable
  String? status;

  @observable
  String? fcmToken;

  @observable
  int unreadNotificationCount = 0;

  // ---- ADD THIS OBSERVABLE ----
  @observable
  String refferCode = '';

  // --- Actions: Methods that modify the state ---

  /// This method is called once from main.dart when the app starts.
  /// It directly loads all persisted data into the store's state.
  @action
  Future<void> init() async {
    // No need for a special flag. Just read from storage and assign directly.
    isLoggedIn = getBoolAsync(IS_LOGGED_IN);
    hasSeenOnboarding = getBoolAsync(HAS_SEEN_ONBOARDING);

    if (isLoggedIn) {
      // If the user is logged in, load all their data.
      // We use nb_utils's getters which provide default values if a key doesn't exist.
      userId = getIntAsync(USER_ID);
      token = getStringAsync(TOKEN);
      name = getStringAsync(NAME);
      email = getStringAsync(EMAIL);
      number = getStringAsync(NUMBER);
      status = getStringAsync(STATUS);
      fcmToken = getStringAsync(FCM_TOKEN);
      refferCode = getStringAsync(REFFER_CODE);
    }
  }

  /// This is the single source for logging a user out.
  @action
  Future<void> logout() async {
    // 1. Reset all in-memory state variables to their default/logged-out values.
    isLoggedIn = false;
    userId = null;
    token = null;
    name = null;
    email = null;
    number = null;
    status = null;
    // Note: We typically don't clear fcmToken or hasSeenOnboarding on logout.

    // 2. Remove all user-specific data from persistent storage.
    await removeKey(IS_LOGGED_IN);
    await removeKey(USER_ID);
    await removeKey(TOKEN);
    await removeKey(NAME);
    await removeKey(EMAIL);
    await removeKey(NUMBER);
    await removeKey(STATUS);
  }

  // --- Individual Setters ---
  // These are now very simple. They update the state and save to storage.
  // This is what your `saveUserData` function will call.

  // ---- ADD THIS ACTION TO SAVE THE REFERRAL CODE ----
  @action
  Future<void> setRefferCode(String value) async {
    refferCode = value;
    await setValue(REFFER_CODE, value);
  }

  @action
  Future<void> setLoggedIn(bool val) async {
    isLoggedIn = val;
    await setValue(IS_LOGGED_IN, val);
  }

  @action
  Future<void> setHasSeenOnboarding(bool val) async {
    hasSeenOnboarding = val;
    await setValue(HAS_SEEN_ONBOARDING, val);
  }

  @action
  Future<void> setUserId(int? val) async {
    userId = val;
    // nb_utils `setValue` handles null by removing the key, which is perfect.
    await setValue(USER_ID, val);
  }

  @action
  Future<void> setToken(String? val) async {
    token = val;
    await setValue(TOKEN, val);
  }

  @action
  Future<void> setName(String? val) async {
    name = val;
    await setValue(NAME, val);
  }

  @action
  Future<void> setEmail(String? val) async {
    email = val;
    await setValue(EMAIL, val);
  }

  @action
  Future<void> setNumber(String? val) async {
    number = val;
    await setValue(NUMBER, val);
  }

  @action
  Future<void> setStatus(String? val) async {
    status = val;
    await setValue(STATUS, val);
  }

  @action
  Future<void> setFcmToken(String? val) async {
    fcmToken = val;
    await setValue(FCM_TOKEN, val);
  }

  // --- Other Actions ---

  @action
  void setLoading(bool val) {
    isLoading = val;
  }

  @action
  void setUnreadNotificationCount(int count) {
    unreadNotificationCount = count;
  }

  @action
  Future<void> fetchUnreadCount() async {
    if (isLoggedIn) {
      // Only fetch if the user is logged in
      final count = await getUnreadNotificationCount();
      setUnreadNotificationCount(count);
    }
  }
}
