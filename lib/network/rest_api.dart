import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart';
import 'package:vlx_property/model/buyer_request_model.dart';
import 'package:vlx_property/model/inquiry_item_model.dart';
import 'package:vlx_property/model/list_property.dart';
import 'package:vlx_property/model/models.dart';
import 'package:vlx_property/model/notification_model.dart';
import 'package:vlx_property/network/network_utils.dart';

import '../model/slider_item_model.dart';
import '../utils/configs.dart';

// --- PUBLIC REQUEST HELPER (A new helper for non-authenticated calls) ---
Future<http.Response> makePublicRequest(String endpoint) async {
  final url = Uri.parse(BASE_URL + endpoint);
  return await http.get(url, headers: {
    'Accept': 'application/json',
  });
}

// Login is a special case (not authenticated)
Future<LoginResponse> loginUser(Map<String, dynamic> request) async {
  log("Login Request: $request");
  var response = await buildHttpResponse('customer/login',
      request: request, method: HttpMethodType.POST);
  var jsonResponse = await handleResponse(response, isLoginRequest: true);
  return LoginResponse.fromJson(jsonResponse);
}

// Saving data is a local operation
Future<void> saveUserData(LoginResponse loginResponse) async {
  // Use kDebugMode to ensure these prints only show up during development.
  if (kDebugMode) {
    print("--- Starting saveUserData ---");
  }

  // --- Step 1: Validate the core response objects ---
  if (loginResponse.data == null) {
    // This is a critical failure. The 'data' object is missing.
    throw Exception("CRASH POINT: Login response is missing 'data' object.");
  }
  if (loginResponse.token == null) {
    // This is also a critical failure. The 'token' is missing.
    throw Exception("CRASH POINT: Login response is missing 'token'.");
  }

  // If we get here, the main objects exist.
  if (kDebugMode) {
    print(
        "[SAVE_USER_DATA] LoginResponse data and token are NOT null. Proceeding...");
  }

  // Assign to a local variable for easier access.
  UserData data = loginResponse.data!;

  // --- Step 2: Save each piece of data, with a print statement before each 'await' ---
  try {
    // ---- Saving User ID ----
    if (data.id != null) {
      if (kDebugMode)
        print("[SAVE_USER_DATA] Attempting to save User ID: ${data.id}");
      await appStore.setUserId(data.id);
      if (kDebugMode) print("[SAVE_USER_DATA] ✅ User ID saved successfully.");
    } else {
      // This is a warning, not a crash. The user ID was null in the response.
      if (kDebugMode)
        print(
            "[SAVE_USER_DATA] ⚠️ WARNING: User ID from API is null. Skipping save.");
    }

    // ---- Saving Token ----
    if (kDebugMode)
      print(
          "[SAVE_USER_DATA] Attempting to save Token: ${loginResponse.token!}");
    await appStore.setToken(loginResponse.token!);
    if (kDebugMode) print("[SAVE_USER_DATA] ✅ Token saved successfully.");

    // ---- Saving Logged In Status ----
    if (kDebugMode)
      print("[SAVE_USER_DATA] Attempting to set LoggedIn status to true.");
    await appStore.setLoggedIn(true);
    if (kDebugMode)
      print("[SAVE_USER_DATA] ✅ LoggedIn status saved successfully.");

    // ---- Saving Username ----
    // The .validate() method from nb_utils is great here because it prevents nulls.
    final String usernameToSave = data.username.validate(value: 'No Name');
    if (kDebugMode)
      print("[SAVE_USER_DATA] Attempting to save Username: $usernameToSave");
    await appStore.setName(usernameToSave);
    if (kDebugMode) print("[SAVE_USER_DATA] ✅ Username saved successfully.");

    // ---- Saving Email ----
    final String emailToSave =
        data.email.validate(value: 'no-email@example.com');
    if (kDebugMode)
      print("[SAVE_USER_DATA] Attempting to save Email: $emailToSave");
    await appStore.setEmail(emailToSave);
    if (kDebugMode) print("[SAVE_USER_DATA] ✅ Email saved successfully.");

    // ---- Saving Mobile Number ----
    final String mobileToSave = data.mobileNo.validate(value: 'N/A');
    if (kDebugMode)
      print("[SAVE_USER_DATA] Attempting to save Mobile Number: $mobileToSave");
    await appStore.setNumber(mobileToSave);
    if (kDebugMode)
      print("[SAVE_USER_DATA] ✅ Mobile Number saved successfully.");

    // ---- Saving Status ----
    final String statusToSave = data.status.validate(value: 'unknown');
    if (kDebugMode)
      print("[SAVE_USER_DATA] Attempting to save Status: $statusToSave");
    await appStore.setStatus(statusToSave);
    if (kDebugMode) print("[SAVE_USER_DATA] ✅ Status saved successfully.");

    // ---- SAVING REFERRAL CODE (NEW) ----
    // The user's reffer_code is available in the 'data' (customer) object.
    final String referralCodeToSave = data.refferCode.validate(value: 'N/A');
    if (kDebugMode) {
      print(
          "[SAVE_USER_DATA] Attempting to save Referral Code: $referralCodeToSave");
    }
    await appStore.setRefferCode(referralCodeToSave);
    if (kDebugMode) {
      print("[SAVE_USER_DATA] ✅ Referral Code saved successfully.");
    }
  } catch (e) {
    // If any of the appStore.set... methods fail, this will catch it.
    if (kDebugMode) {
      print(
          "--- CRASH POINT: An error occurred inside the try block of saveUserData ---");
      print("Error details: $e");
    }
    // Re-throw the exception so the UI layer can handle it (e.g., show a toast).
    throw Exception("Failed during data saving process. Error: $e");
  }

  if (kDebugMode) {
    print("--- Finished saveUserData successfully ---");
  }
}

// Register is a special case (not authenticated)
Future<LoginResponse> registerUser(Map<String, dynamic> request) async {
  log("Registration Request: $request");
  final response = await buildHttpResponse('customer/register',
      request: request, method: HttpMethodType.POST);
  final jsonResponse = await handleResponse(response);
  return LoginResponse.fromJson(jsonResponse);
}

/// =================================================================================
/// ============================= MANUAL LOGOUT FUNCTION ============================
/// =================================================================================
/// This is called when the user physically clicks a "Logout" button.
Future<void> logoutUser() async {
  // First, try to invalidate the token on the server.
  // We wrap this in a try-catch because it might fail if the token is already
  // expired, but we still want to proceed with the local logout.
  try {
    if (appStore.token.isEmptyOrNull) {
      await makeAuthenticatedRequest('customer/logout',
          method: HttpMethodType.POST);
      log('Successfully invalidated server token.');
    }
  } catch (e) {
    log("Server logout failed, proceeding with local logout. Error: $e");
  }

  // Finally, trigger the guaranteed local data clearing and redirection.
  forceLogoutAndRedirect(message: "You have been logged out successfully.");
}

// All functions below now implicitly trust the robust handlers

Future<UserData> updateProfile(
    {required String name, File? profileImage}) async {
  try {
    Map<String, String> fields = {'name': name};
    List<http.MultipartFile> files = [];
    if (profileImage != null) {
      files.add(await http.MultipartFile.fromPath(
          'profile_picture', profileImage.path));
    }
    final response = await makeAuthenticatedMultipartRequest(
        'customer/profile/update',
        fields: fields,
        files: files);
    final jsonResponse = await handleResponse(response);
    return UserData.fromJson(jsonResponse['customer']);
  } catch (e) {
    log('updateProfile failed: $e');
    rethrow;
  }
}

Future<void> createListing(Map<String, String> data, List<XFile> images) async {
  try {
    List<http.MultipartFile> imageFiles = [];
    for (var imageFile in images) {
      imageFiles
          .add(await http.MultipartFile.fromPath('images[]', imageFile.path));
    }
    final response = await makeAuthenticatedMultipartRequest('listings/create',
        fields: data, files: imageFiles);
    await handleResponse(response);
  } catch (e) {
    log('createListing failed: $e');
    rethrow;
  }
}

Future<Map<String, dynamic>> updateListing({
  required int listingId,
  required Map<String, String> requestData,
  List<File>? newImages,
  List<String>? imagesToKeep,
}) async {
  try {
    Map<String, String> fields = {...requestData};
    if (imagesToKeep != null) {
      for (int i = 0; i < imagesToKeep.length; i++) {
        fields['images_to_keep[$i]'] = imagesToKeep[i];
      }
    }
    List<http.MultipartFile> files = [];
    if (newImages != null) {
      for (var file in newImages) {
        files.add(await http.MultipartFile.fromPath('new_images[]', file.path));
      }
    }
    final response = await makeAuthenticatedMultipartRequest(
        'listings/$listingId/update',
        fields: fields,
        files: files);
    return await handleResponse(response);
  } catch (e) {
    log('updateListing failed: $e');
    rethrow;
  }
}

// --- NEW API FUNCTION FOR SLIDERS ---
Future<List<SliderItem>> getActiveSliders() async {
  try {
    // Note: We use the public request method as sliders are for everyone.
    final response = await makePublicRequest('sliders');
    final jsonResponse = await handleResponse(response);
    return (jsonResponse as List)
        .map((data) => SliderItem.fromJson(data))
        .toList();
  } catch (e) {
    log('Failed to fetch sliders: $e');
    rethrow;
  }
}

Future<List<Listing>> getMyListings() async {
  try {
    final response = await makeAuthenticatedRequest('customer/my-listings');
    final jsonResponse = await handleResponse(response);
    return (jsonResponse as List)
        .map((data) => Listing.fromJson(data))
        .toList();
  } catch (e) {
    log('Failed to fetch listings: $e');
    rethrow;
  }
}

Future<void> deleteListing(int listingId) async {
  try {
    final response = await makeAuthenticatedRequest('listings/$listingId',
        method: HttpMethodType.DELETE);
    await handleResponse(response);
  } catch (e) {
    log('Failed to delete listing $listingId: $e');
    rethrow;
  }
}

// ... (All other API functions remain the same as they already use the robust handlers)
// Example:
Future<void> createRequest(Map<String, dynamic> data) async {
  try {
    final response = await makeAuthenticatedRequest(
      'requests/create',
      method: HttpMethodType.POST,
      request: data,
    );
    await handleResponse(response);
  } catch (e) {
    log('Error during createRequest: $e');
    rethrow;
  }
}

// (Include all your other API functions like updateRequest, getMyRequests, etc. here without changes)
Future<void> updateRequest(
    {required int requestId, required Map<String, dynamic> data}) async {
  try {
    final response = await makeAuthenticatedRequest(
      'requests/update/$requestId',
      method: HttpMethodType.POST,
      request: data,
    );
    await handleResponse(response);
    log('Update Request Successful');
  } catch (e) {
    log('Error during updateRequest: $e');
    rethrow;
  }
}

Future<List<BuyerRequest>> getMyRequests() async {
  try {
    final response = await makeAuthenticatedRequest('customer/my-requests');
    final jsonResponse = await handleResponse(response);
    return (jsonResponse as List)
        .map((data) => BuyerRequest.fromJson(data))
        .toList();
  } catch (e) {
    log('Failed to fetch requests: $e');
    rethrow;
  }
}

Future<void> deleteRequest(int requestId) async {
  try {
    final response = await makeAuthenticatedRequest('requests/$requestId',
        method: HttpMethodType.DELETE);
    await handleResponse(response);
  } catch (e) {
    log('Failed to delete request $requestId: $e');
    rethrow;
  }
}

List<InquiryItem> _parseInquiryList(List<dynamic> jsonList) {
  return jsonList
      .map((json) => InquiryItem.fromJson(json as Map<String, dynamic>))
      .toList();
}

Future<List<InquiryItem>> getPendingInquiries() async {
  final response = await makeAuthenticatedRequest('requests-screen/pending');
  final jsonList = await handleResponse(response);
  return _parseInquiryList(jsonList);
}

Future<List<InquiryItem>> getApprovedRequests() async {
  final response = await makeAuthenticatedRequest('requests-screen/approved');
  final jsonList = await handleResponse(response);
  return _parseInquiryList(jsonList);
}

Future<List<InquiryItem>> getRejectedRequests() async {
  final response = await makeAuthenticatedRequest('requests-screen/rejected');
  final jsonList = await handleResponse(response);
  return _parseInquiryList(jsonList);
}

Future<void> actionInquiry(
    int listingId, int buyerRequestId, String status) async {
  final response = await makeAuthenticatedRequest(
    'inquiries/action',
    method: HttpMethodType.POST,
    request: {
      'listing_id': listingId,
      'buyer_request_id': buyerRequestId,
      'status': status
    },
  );
  await handleResponse(response);
}

/// Fetches a paginated list of notifications for the current user.
Future<List<NotificationModel>> getNotifications() async {
  try {
    // Assuming 'notifications' is your endpoint for the index method
    final response = await makeAuthenticatedRequest('notifications');
    final jsonResponse = await handleResponse(response);

    // The API returns a paginated structure, the list is in the 'data' key
    return (jsonResponse['data'] as List)
        .map((data) => NotificationModel.fromJson(data))
        .toList();
  } catch (e) {
    log('Failed to fetch notifications: $e');
    rethrow; // Rethrow to be caught by the FutureBuilder
  }
}

/// Marks a single notification as read on the server.
Future<void> markNotificationAsRead(int notificationId) async {
  try {
    // Using a POST request as defined in the routes
    final response = await makeAuthenticatedRequest(
        'notifications/$notificationId/read',
        method: HttpMethodType.POST);
    await handleResponse(response); // We just need to ensure it was successful
  } catch (e) {
    log('Failed to mark notification as read: $e');
    // Don't rethrow, as the UI can handle this gracefully
  }
}

/// Marks all of the user's notifications as read on the server.
Future<void> markAllNotificationsAsRead() async {
  try {
    final response = await makeAuthenticatedRequest('notifications/read-all',
        method: HttpMethodType.POST);
    await handleResponse(response);
  } catch (e) {
    log('Failed to mark all notifications as read: $e');
    toast('Could not mark all as read. Please try again.');
  }
}

Future<int> getUnreadNotificationCount() async {
  try {
    final response =
        await makeAuthenticatedRequest('notifications/unread-count');
    final jsonResponse = await handleResponse(response);
    // The API returns {'unread_count': 5}, so we extract the value.
    return jsonResponse['unread_count'] as int;
  } catch (e) {
    log('Failed to fetch unread notification count: $e');
    // Return 0 on failure so the app doesn't crash.
    return 0;
  }
}

Future<Map<String, dynamic>> getReferralData() async {
  try {
    // 1. Make the authenticated GET request to the 'referrals' endpoint.
    // This helper likely adds the base URL and authorization headers.
    final response = await makeAuthenticatedRequest('referrals');

    // 2. Handle the response. This helper likely checks the status code
    // and decodes the JSON body. We expect it to return a decoded JSON object.
    final dynamic decodedJson = await handleResponse(response);

    // 3. IMPORTANT: The API returns a Map (JSON object), not a list.
    // We must ensure the type is correct before returning.
    // The calling code in ProfileScreen expects a Map<String, dynamic>.
    if (decodedJson is Map<String, dynamic>) {
      return decodedJson;
    } else {
      // This is a safeguard in case handleResponse returns something unexpected.
      throw 'Invalid data format received from server.';
    }
  } catch (e) {
    // Log the error and re-throw it so the UI can handle it.
    log('Error in getReferralData: $e');
    rethrow;
  }
}

Future<void> deleteAccount(String userId) async {
  try {
    final response = await makeAuthenticatedRequest('deleteaccount/$userId',
        method: HttpMethodType.GET);
    await handleResponse(response);
  } catch (e) {
    log('Failed to delete Account $userId: $e');
    rethrow;
  }
}
