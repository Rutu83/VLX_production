// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_store.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$AppStore on _AppStore, Store {
  late final _$isLoadingAtom =
      Atom(name: '_AppStore.isLoading', context: context);

  @override
  bool get isLoading {
    _$isLoadingAtom.reportRead();
    return super.isLoading;
  }

  @override
  set isLoading(bool value) {
    _$isLoadingAtom.reportWrite(value, super.isLoading, () {
      super.isLoading = value;
    });
  }

  late final _$isLoggedInAtom =
      Atom(name: '_AppStore.isLoggedIn', context: context);

  @override
  bool get isLoggedIn {
    _$isLoggedInAtom.reportRead();
    return super.isLoggedIn;
  }

  @override
  set isLoggedIn(bool value) {
    _$isLoggedInAtom.reportWrite(value, super.isLoggedIn, () {
      super.isLoggedIn = value;
    });
  }

  late final _$hasSeenOnboardingAtom =
      Atom(name: '_AppStore.hasSeenOnboarding', context: context);

  @override
  bool get hasSeenOnboarding {
    _$hasSeenOnboardingAtom.reportRead();
    return super.hasSeenOnboarding;
  }

  @override
  set hasSeenOnboarding(bool value) {
    _$hasSeenOnboardingAtom.reportWrite(value, super.hasSeenOnboarding, () {
      super.hasSeenOnboarding = value;
    });
  }

  late final _$userIdAtom = Atom(name: '_AppStore.userId', context: context);

  @override
  int? get userId {
    _$userIdAtom.reportRead();
    return super.userId;
  }

  @override
  set userId(int? value) {
    _$userIdAtom.reportWrite(value, super.userId, () {
      super.userId = value;
    });
  }

  late final _$tokenAtom = Atom(name: '_AppStore.token', context: context);

  @override
  String? get token {
    _$tokenAtom.reportRead();
    return super.token;
  }

  @override
  set token(String? value) {
    _$tokenAtom.reportWrite(value, super.token, () {
      super.token = value;
    });
  }

  late final _$nameAtom = Atom(name: '_AppStore.name', context: context);

  @override
  String? get name {
    _$nameAtom.reportRead();
    return super.name;
  }

  @override
  set name(String? value) {
    _$nameAtom.reportWrite(value, super.name, () {
      super.name = value;
    });
  }

  late final _$emailAtom = Atom(name: '_AppStore.email', context: context);

  @override
  String? get email {
    _$emailAtom.reportRead();
    return super.email;
  }

  @override
  set email(String? value) {
    _$emailAtom.reportWrite(value, super.email, () {
      super.email = value;
    });
  }

  late final _$numberAtom = Atom(name: '_AppStore.number', context: context);

  @override
  String? get number {
    _$numberAtom.reportRead();
    return super.number;
  }

  @override
  set number(String? value) {
    _$numberAtom.reportWrite(value, super.number, () {
      super.number = value;
    });
  }

  late final _$statusAtom = Atom(name: '_AppStore.status', context: context);

  @override
  String? get status {
    _$statusAtom.reportRead();
    return super.status;
  }

  @override
  set status(String? value) {
    _$statusAtom.reportWrite(value, super.status, () {
      super.status = value;
    });
  }

  late final _$fcmTokenAtom =
      Atom(name: '_AppStore.fcmToken', context: context);

  @override
  String? get fcmToken {
    _$fcmTokenAtom.reportRead();
    return super.fcmToken;
  }

  @override
  set fcmToken(String? value) {
    _$fcmTokenAtom.reportWrite(value, super.fcmToken, () {
      super.fcmToken = value;
    });
  }

  late final _$unreadNotificationCountAtom =
      Atom(name: '_AppStore.unreadNotificationCount', context: context);

  @override
  int get unreadNotificationCount {
    _$unreadNotificationCountAtom.reportRead();
    return super.unreadNotificationCount;
  }

  @override
  set unreadNotificationCount(int value) {
    _$unreadNotificationCountAtom
        .reportWrite(value, super.unreadNotificationCount, () {
      super.unreadNotificationCount = value;
    });
  }

  late final _$initAsyncAction =
      AsyncAction('_AppStore.init', context: context);

  @override
  Future<void> init() {
    return _$initAsyncAction.run(() => super.init());
  }

  late final _$logoutAsyncAction =
      AsyncAction('_AppStore.logout', context: context);

  @override
  Future<void> logout() {
    return _$logoutAsyncAction.run(() => super.logout());
  }

  late final _$setLoggedInAsyncAction =
      AsyncAction('_AppStore.setLoggedIn', context: context);

  @override
  Future<void> setLoggedIn(bool val) {
    return _$setLoggedInAsyncAction.run(() => super.setLoggedIn(val));
  }

  late final _$setHasSeenOnboardingAsyncAction =
      AsyncAction('_AppStore.setHasSeenOnboarding', context: context);

  @override
  Future<void> setHasSeenOnboarding(bool val) {
    return _$setHasSeenOnboardingAsyncAction
        .run(() => super.setHasSeenOnboarding(val));
  }

  late final _$setUserIdAsyncAction =
      AsyncAction('_AppStore.setUserId', context: context);

  @override
  Future<void> setUserId(int? val) {
    return _$setUserIdAsyncAction.run(() => super.setUserId(val));
  }

  late final _$setTokenAsyncAction =
      AsyncAction('_AppStore.setToken', context: context);

  @override
  Future<void> setToken(String? val) {
    return _$setTokenAsyncAction.run(() => super.setToken(val));
  }

  late final _$setNameAsyncAction =
      AsyncAction('_AppStore.setName', context: context);

  @override
  Future<void> setName(String? val) {
    return _$setNameAsyncAction.run(() => super.setName(val));
  }

  late final _$setEmailAsyncAction =
      AsyncAction('_AppStore.setEmail', context: context);

  @override
  Future<void> setEmail(String? val) {
    return _$setEmailAsyncAction.run(() => super.setEmail(val));
  }

  late final _$setNumberAsyncAction =
      AsyncAction('_AppStore.setNumber', context: context);

  @override
  Future<void> setNumber(String? val) {
    return _$setNumberAsyncAction.run(() => super.setNumber(val));
  }

  late final _$setStatusAsyncAction =
      AsyncAction('_AppStore.setStatus', context: context);

  @override
  Future<void> setStatus(String? val) {
    return _$setStatusAsyncAction.run(() => super.setStatus(val));
  }

  late final _$setFcmTokenAsyncAction =
      AsyncAction('_AppStore.setFcmToken', context: context);

  @override
  Future<void> setFcmToken(String? val) {
    return _$setFcmTokenAsyncAction.run(() => super.setFcmToken(val));
  }

  late final _$fetchUnreadCountAsyncAction =
      AsyncAction('_AppStore.fetchUnreadCount', context: context);

  @override
  Future<void> fetchUnreadCount() {
    return _$fetchUnreadCountAsyncAction.run(() => super.fetchUnreadCount());
  }

  late final _$_AppStoreActionController =
      ActionController(name: '_AppStore', context: context);

  @override
  void setLoading(bool val) {
    final _$actionInfo =
        _$_AppStoreActionController.startAction(name: '_AppStore.setLoading');
    try {
      return super.setLoading(val);
    } finally {
      _$_AppStoreActionController.endAction(_$actionInfo);
    }
  }

  @override
  void setUnreadNotificationCount(int count) {
    final _$actionInfo = _$_AppStoreActionController.startAction(
        name: '_AppStore.setUnreadNotificationCount');
    try {
      return super.setUnreadNotificationCount(count);
    } finally {
      _$_AppStoreActionController.endAction(_$actionInfo);
    }
  }

  @override
  String toString() {
    return '''
isLoading: ${isLoading},
isLoggedIn: ${isLoggedIn},
hasSeenOnboarding: ${hasSeenOnboarding},
userId: ${userId},
token: ${token},
name: ${name},
email: ${email},
number: ${number},
status: ${status},
fcmToken: ${fcmToken},
unreadNotificationCount: ${unreadNotificationCount}
    ''';
  }
}
