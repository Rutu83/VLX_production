import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:cross_file/cross_file.dart'; // Provides the XFile class
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart';
import 'package:vlx_property/model/buyer_request_model.dart';
import 'package:vlx_property/model/inquiry_item_model.dart';
import 'package:vlx_property/model/list_property.dart';
import 'package:vlx_property/model/models.dart';
import 'package:vlx_property/model/notification_model.dart';
import 'package:vlx_property/network/network_utils.dart';

import '../model/pending_request_match_model.dart';
import '../model/slider_item_model.dart';
import '../utils/configs.dart';
import 'api_ride_lift.dart';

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

Future<List<Listing>> getPendingMatchesForBuyer() async {
  // 1. MAKE THE API CALL (GET request)
  final response = await makeAuthenticatedRequest(
      'requests-screen/buyer-matches');
  final jsonResponse = await handleResponse(response);

  return (jsonResponse as List)
      .map((data) => Listing.fromJson(data))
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

Future<List<Listing>> getNearbyListings({
  required double latitude,
  required double longitude,
  required String category,
  double radiusInKm = 20.0,
}) async {
  try {
    // 1. Define the endpoint. This matches your route in api.php.
    const String endpoint = 'listings/nearby';

    // 2. Construct the query parameters.
    final Map<String, String> queryParams = {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'category': category,
      'radius': radiusInKm.toString(),
    };

    // 3. Create the full URI with query parameters.
    final uri = Uri.parse(BASE_URL + endpoint).replace(queryParameters: queryParams);

    // 4. Make the public HTTP GET request.
    final response = await http.get(uri, headers: {
      'Accept': 'application/json',
    });

    // 5. Use your existing helper to handle status codes and decode the JSON body.
    // This will return a Map<String, dynamic> because the response is paginated.
    final jsonResponse = await handleResponse(response);

    // 6. **CRITICAL CHANGE:** Extract the list from the 'data' key.
    //    Laravel's paginate() method wraps the list in a 'data' field.
    if (jsonResponse['data'] is List) {
      final List<dynamic> dataList = jsonResponse['data'];

      // 7. Map the extracted list to your Listing model.
      return dataList
          .map((data) => Listing.fromJson(data as Map<String, dynamic>))
          .toList();
    } else {
      // If the 'data' key is not a list or is missing, return an empty list.
      log('API response for nearby listings did not contain a valid "data" list.');
      return [];
    }

  } catch (e) {
    // 8. Handle any errors during the process.
    log('Failed to fetch nearby listings: $e');
    rethrow;
  }
}

// network/rest_api.dart

Future<Map<String, dynamic>> driverRegister({
  // profile
  required String driverName,
  required String mobile,
  required String address,
  required String city,
  required double ratePerKm,
  required String licenseNo,
  // vehicle (NOTE: now includes type, name, company)
  required int vehicleType,          // 3 or 4
  required String vehicleName,
  required String company,
  String? make,
  String? model,
  String? color,
  required String plateNo,
  required int capacity,
}) async {
  final payload = {
    'driver_name': driverName,
    'mobile': mobile,
    'address': address,
    'city': city,
    'rate_per_km': ratePerKm,
    'license_no': licenseNo,
    'vehicle': {
      'vehicle_type': vehicleType,   // REQUIRED
      'vehicle_name': vehicleName,   // REQUIRED
      'company': company,            // REQUIRED
      'make': make,
      'model': model,
      'color': color,
      'plate_no': plateNo,
      'capacity': capacity,
    }
  };

  final resp = await makeAuthenticatedRequest(
    'driver/register',
    method: HttpMethodType.POST,
    request: payload,
  );
  return await handleResponse(resp);
}

Future<Map<String, dynamic>> liftBookOffer(int offerId, {int seats = 1}) async {
  final resp = await makeAuthenticatedRequest(
    'lift-offers/$offerId/book',
    method: HttpMethodType.POST,
    request: {'seats_booked': seats},
  );
  return await handleResponse(resp);
}


Future<Map<String, dynamic>> createPassengerRequest({
  required String mobile,
  required double startLat,
  required double startLng,
  String? startCity,
  required double endLat,
  required double endLng,
  String? endCity,
  String? desiredDate, // 'YYYY-MM-DD'
  String? desiredTime, // 'HH:mm'
}) async {
  final Map<String, dynamic> requestBody = {
    'mobile': mobile,
    'start_lat': startLat,
    'start_lng': startLng,
    if (startCity != null && startCity.isNotEmpty) 'start_city': startCity,
    'end_lat': endLat,
    'end_lng': endLng,
    if (endCity != null && endCity.isNotEmpty) 'end_city': endCity,
    if (desiredDate != null && desiredDate.isNotEmpty) 'desired_date': desiredDate,
    if (desiredTime != null && desiredTime.isNotEmpty) 'desired_time': desiredTime,
  };

  final resp = await makeAuthenticatedRequest(
    'passenger-requests',                 // POST /api/passenger-requests
    method: HttpMethodType.POST,
    request: requestBody,
  );

  final json = await handleResponse(resp);
  return Map<String, dynamic>.from(json as Map);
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




/// GET /driver/registration/me
Future<Map<String, dynamic>?> driverMe() async {
  final resp = await makeAuthenticatedRequest('driver/registration/me');
  final json = await handleResponse(resp);
  if (json == null) return null;
  return json as Map<String, dynamic>;
}

/// PATCH /driver/registration
Future<Map<String, dynamic>> driverUpdate({String? licenseNo, String? city}) async {
  final resp = await makeAuthenticatedRequest(
    'driver/registration',
    method: HttpMethodType.POST,
    request: {'license_no': licenseNo, 'city': city},
  );
  return await handleResponse(resp);
}

/// PATCH /driver/presence
Future<Map<String, dynamic>> driverPresenceUpdate({
  required bool isOnline,
  double? lat,
  double? lng,
}) async {
  final resp = await makeAuthenticatedRequest(
    'driver/presence',
    method: HttpMethodType.POST,
    request: {'is_online': isOnline, 'lat': lat, 'lng': lng},
  );
  return await handleResponse(resp);
}

/// GET /driver/presence/me
Future<Map<String, dynamic>?> driverPresenceMe() async {
  final resp = await makeAuthenticatedRequest('driver/presence/me');
  final json = await handleResponse(resp);
  if (json == null) return null;
  return json as Map<String, dynamic>;
}


/// GET /drivers/nearby?lat=..&lng=..&radius_km=..
Future<List<Map<String, dynamic>>> driversNearby({
  required double lat,
  required double lng,
  double radiusKm = 5,
}) async {
  final uri = Uri.parse(BASE_URL + 'drivers/nearby').replace(queryParameters: {
    'lat': lat.toString(),
    'lng': lng.toString(),
    'radius_km': radiusKm.toString(),
  });
  final resp = await makeAuthenticatedRequest(uri.toString().replaceFirst(BASE_URL, ''));
  final json = await handleResponse(resp);
  return (json as List).cast<Map<String, dynamic>>();
}

/// POST /lifts
Future<Map<String, dynamic>> liftCreateOffer({
  required double startLat,
  required double startLng,
  String? startCity,
  required double endLat,
  required double endLng,
  String? endCity,
  required String departureTimeIso, // e.g. "2025-10-12T09:30:00Z"
  required int seatsTotal,
  required double pricePerSeat,
  String? notes,
  int? vehicleId,
}) async {
  final payload = {
    'start': {'lat': startLat, 'lng': startLng, 'city': startCity},
    'end': {'lat': endLat, 'lng': endLng, 'city': endCity},
    'departure_time': departureTimeIso,
    'seats_total': seatsTotal,
    'price_per_seat': pricePerSeat,
    'notes': notes,
    'vehicle_id': vehicleId,
  };
  final resp = await makeAuthenticatedRequest(
    'lifts',
    method: HttpMethodType.POST,
    request: payload,
  );
  return await handleResponse(resp);
}

/// GET /lifts/search?from_lat=..&from_lng=..&to_lat=..&to_lng=..&date=..&seats=..&price_max=..
Future<List<Map<String, dynamic>>> liftSearch({
  double? fromLat,
  double? fromLng,
  double? toLat,
  double? toLng,
  String? date, // 'YYYY-MM-DD'
  int? seats,
  double? priceMax,
}) async {
  final params = {
    if (fromLat != null) 'from_lat': fromLat.toString(),
    if (fromLng != null) 'from_lng': fromLng.toString(),
    if (toLat != null) 'to_lat': toLat.toString(),
    if (toLng != null) 'to_lng': toLng.toString(),
    if (date != null) 'date': date,
    if (seats != null) 'seats': seats.toString(),
    if (priceMax != null) 'price_max': priceMax.toString(),
  };
  final uri =
  Uri.parse(BASE_URL + 'lifts/search').replace(queryParameters: params);
  final resp = await makeAuthenticatedRequest(uri.toString().replaceFirst(BASE_URL, ''));
  final json = await handleResponse(resp);
  // support paginator or plain list
  if (json is Map && json['data'] is List) {
    return (json['data'] as List).cast<Map<String, dynamic>>();
  }
  return (json as List).cast<Map<String, dynamic>>();
}

/// GET /lifts/me?status=...
Future<List<Map<String, dynamic>>> liftMyOffers({String? status}) async {
  final uri = Uri.parse(BASE_URL + 'lifts/me')
      .replace(queryParameters: {if (status != null) 'status': status});
  final resp =
  await makeAuthenticatedRequest(uri.toString().replaceFirst(BASE_URL, ''));
  final json = await handleResponse(resp);
  if (json is Map && json['data'] is List) {
    return (json['data'] as List).cast<Map<String, dynamic>>();
  }
  return (json as List).cast<Map<String, dynamic>>();
}

/// PATCH /lifts/{id}/cancel
Future<Map<String, dynamic>> liftCancelOffer(int offerId) async {
  final resp = await makeAuthenticatedRequest(
    'lifts/$offerId/cancel',
    method: HttpMethodType.POST,
  );
  return await handleResponse(resp);
}

/// POST /lifts/{offerId}/book
Future<Map<String, dynamic>> liftBook({
  required int offerId,
  required int seatsBooked,
}) async {
  final resp = await makeAuthenticatedRequest(
    'lifts/$offerId/book',
    method: HttpMethodType.POST,
    request: {'seats_booked': seatsBooked},
  );
  return await handleResponse(resp);
}

/// PATCH /lift-bookings/{id}  (status: cancelled|completed|refunded)
Future<Map<String, dynamic>> liftUpdateBooking({
  required int bookingId,
  required String status,
}) async {
  final resp = await makeAuthenticatedRequest(
    'lift-bookings/$bookingId',
    method: HttpMethodType.POST,
    request: {'status': status},
  );
  return await handleResponse(resp);
}

/// GET /lift-bookings/me?status=...
Future<List<Map<String, dynamic>>> liftMyBookings({String? status}) async {
  final uri = Uri.parse(BASE_URL + 'lift-bookings/me')
      .replace(queryParameters: {if (status != null) 'status': status});
  final resp =
  await makeAuthenticatedRequest(uri.toString().replaceFirst(BASE_URL, ''));
  final json = await handleResponse(resp);
  if (json is Map && json['data'] is List) {
    return (json['data'] as List).cast<Map<String, dynamic>>();
  }
  return (json as List).cast<Map<String, dynamic>>();
}

/// POST /ride/requests
Future<Map<String, dynamic>> rideCreateRequest({
  required double pickupLat,
  required double pickupLng,
  String? pickupAddress,
  required double dropLat,
  required double dropLng,
  String? dropAddress,
  required int seats,
  String rideType = 'sedan',
  double? maxPrice,
}) async {
  final payload = {
    'pickup': {'lat': pickupLat, 'lng': pickupLng, 'address': pickupAddress},
    'drop': {'lat': dropLat, 'lng': dropLng, 'address': dropAddress},
    'seats': seats,
    'ride_type': rideType,
    'max_price': maxPrice,
  };
  final resp = await makeAuthenticatedRequest(
    'ride/requests',
    method: HttpMethodType.POST,
    request: payload,
  );
  return await handleResponse(resp); // newly created request
}

/// GET /ride/requests/me
Future<List<Map<String, dynamic>>> rideMyRequests() async {
  final resp = await makeAuthenticatedRequest('ride/requests/me');
  final json = await handleResponse(resp);
  // might be paginated; support both formats
  if (json is Map && json['data'] is List) {
    return (json['data'] as List).cast<Map<String, dynamic>>();
  }
  return (json as List).cast<Map<String, dynamic>>();
}

/// PATCH /ride/requests/{id}/cancel
Future<Map<String, dynamic>> rideCancelRequest(int requestId) async {
  final resp = await makeAuthenticatedRequest(
    'ride/requests/$requestId/cancel',
    method: HttpMethodType.POST,
  );
  return await handleResponse(resp);
}

/// GET /ride/requests/nearby?lat=..&lng=..&radius_km=..&ride_type=..
Future<List<Map<String, dynamic>>> rideNearbyRequests({
  required double lat,
  required double lng,
  double radiusKm = 5,
  String? rideType,
}) async {
  final params = {
    'lat': lat.toString(),
    'lng': lng.toString(),
    'radius_km': radiusKm.toString(),
    if (rideType != null) 'ride_type': rideType,
  };
  final uri = Uri.parse(BASE_URL + 'ride/requests/nearby')
      .replace(queryParameters: params);
  final resp = await makeAuthenticatedRequest(uri.toString().replaceFirst(BASE_URL, ''));
  final json = await handleResponse(resp);
  return (json as List).cast<Map<String, dynamic>>();
}

/// POST /rides/{requestId}/accept
Future<Map<String, dynamic>> rideAcceptRequest(int requestId, {int? vehicleId}) async {
  final resp = await makeAuthenticatedRequest(
    'rides/$requestId/accept',
    method: HttpMethodType.POST,
    request: {'vehicle_id': vehicleId},
  );
  return await handleResponse(resp); // returns ride
}

/// PATCH /rides/{id}/status
Future<Map<String, dynamic>> rideUpdateStatus(
    int rideId, {
      required String status, // accepted|arriving|in_progress|completed|cancelled
      double? distanceKm,
      double? durationMin,
      double? fareAmount,
      String? cancelReason,
    }) async {
  final payload = {
    'status': status,
    'distance_km': distanceKm,
    'duration_min': durationMin,
    'fare_amount': fareAmount,
    'cancel_reason': cancelReason,
  };
  final resp = await makeAuthenticatedRequest(
    'rides/$rideId/status',
    method: HttpMethodType.POST,
    request: payload,
  );
  return await handleResponse(resp);
}

/// GET /rides/me?role=driver|passenger&status=...
Future<List<Map<String, dynamic>>> ridesMe({required String role, String? status}) async {
  final params = {
    'role': role,
    if (status != null) 'status': status,
  };
  final uri =
  Uri.parse(BASE_URL + 'rides/me').replace(queryParameters: params);
  final resp = await makeAuthenticatedRequest(uri.toString().replaceFirst(BASE_URL, ''));
  final json = await handleResponse(resp);
  // paginator safety
  if (json is Map && json['data'] is List) {
    return (json['data'] as List).cast<Map<String, dynamic>>();
  }
  return (json as List).cast<Map<String, dynamic>>();
}



/// --------- MODELS ----------
class PresenceMe {
  final bool isOnline;
  PresenceMe(this.isOnline);
}

class RideUI {
  final int id;
  final String status;
  final String? pickupName;
  final String? dropName;
  final double? fare;

  RideUI({required this.id, required this.status, this.pickupName, this.dropName, this.fare});

  static RideUI fromMap(Map<String, dynamic> m) {
    double? _d(dynamic v) {
      if (v == null) return null;
      if (v is double) return v;
      if (v is int) return v.toDouble();
      if (v is String) return double.tryParse(v);
      return null;
    }
    int _i(dynamic v) {
      if (v is int) return v;
      if (v is String) return int.tryParse(v) ?? 0;
      if (v is double) return v.toInt();
      return 0;
    }
    return RideUI(
      id: _i(m['id']),
      status: (m['status'] as String?)?.trim() ?? 'accepted',
      pickupName: (m['pickup_name'] as String?)?.trim(),
      dropName: (m['drop_name'] as String?)?.trim(),
      fare: _d(m['fare_amount']),
    );
  }
}



Future<void> driverPresenceSet(bool online, {double? lat, double? lng}) async {
  final resp = await makeAuthenticatedRequest(
    'driver/presence',
    method: HttpMethodType.POST,
    request: {
      'is_online': online ? 1 : 0,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
    },
  );
  await handleResponse(resp);
}

/// --------- NEARBY RIDE REQUESTS ----------
Future<List<Map<String, dynamic>>> rideRequestsNearby({
  required double lat,
  required double lng,
  double radiusKm = 4,
}) async {
  final resp = await makeAuthenticatedRequest(
    'ride/requests/nearby?lat=$lat&lng=$lng&radius_km=$radiusKm',
  );
  final json = await handleResponse(resp);

  if (json is List) return json.cast<Map<String, dynamic>>();
  if (json is Map && json['data'] is List) {
    return (json['data'] as List).cast<Map<String, dynamic>>();
  }
  return <Map<String, dynamic>>[];
}

/// --------- ACCEPT / ACTIVE / STATUS ----------

Future<LiftOffer> liftOfferDetails(int offerId) async {
  final resp = await makeAuthenticatedRequest('lift/offers/$offerId');
  final json = await handleResponse(resp);

  Map data;
  if (json is Map && json['data'] is Map) {
    data = json['data'] as Map;
  } else if (json is Map) {
    data = json;
  } else {
    data = {};
  }
  return LiftOffer.fromMap(data.cast<String, dynamic>());
}


Future<void> liftRequestSeat({
  required int offerId,
  required int seats,
  String? note,
}) async {
  final resp = await makeAuthenticatedRequest(
    'lift/offers/$offerId/requests',
    method: HttpMethodType.POST,
    request: {
      'seats': seats,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    },
  );
  await handleResponse(resp);
}


class LiftOffer {
  final int id;
  final String? startCity;
  final String? endCity;
  final DateTime departureTime;
  final double pricePerSeat;
  final int seatsLeft;
  final String? driverName;
  final String? vehicleLabel;

  const LiftOffer({
    required this.id,
    required this.startCity,
    required this.endCity,
    required this.departureTime,
    required this.pricePerSeat,
    required this.seatsLeft,
    required this.driverName,
    required this.vehicleLabel,
  });

  static double _asDouble(dynamic v, {double fallback = 0}) {
    if (v == null) return fallback;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? fallback;
  }

  static int _asInt(dynamic v, {int fallback = 0}) {
    if (v == null) return fallback;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? fallback;
  }

  static String? _asString(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  static DateTime _asDateTime(dynamic v, {DateTime? fallback}) {
    if (v == null) return fallback ?? DateTime.now();
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString()) ?? (fallback ?? DateTime.now());
  }

  factory LiftOffer.fromMap(Map<String, dynamic> map) {
    final dtRaw = map['departure_time'] ?? map['departureTime'];
    final priceRaw = map['price_per_seat'] ?? map['pricePerSeat'];
    final seatsRaw = map['seats_left'] ?? map['seatsLeft'];

    return LiftOffer(
      id: _asInt(map['id']),
      startCity: _asString(map['start_city'] ?? map['startCity']),
      endCity: _asString(map['end_city'] ?? map['endCity']),
      departureTime: _asDateTime(dtRaw),
      pricePerSeat: _asDouble(priceRaw),
      seatsLeft: _asInt(seatsRaw),
      driverName: _asString(map['driver_name'] ?? map['driverName']),
      vehicleLabel: _asString(map['vehicle_label'] ?? map['vehicleLabel']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'start_city': startCity,
    'end_city': endCity,
    'departure_time': departureTime.toIso8601String(),
    'price_per_seat': pricePerSeat,
    'seats_left': seatsLeft,
    'driver_name': driverName,
    'vehicle_label': vehicleLabel,
  };
}


/// --------- LIFT OFFER (used by CreateLift and OfferLift screens) ----------

/// ==================== TRIP HISTORY (Lift) ====================
/// Server route: Route::get('/trip-history', [TripHistoryController::class, 'index']);
/// Details route: GET /trip-history/show?role=driver|passenger&kind=lift&offer_id=.. or request_id=..

/// Low-level index fetch (raw server JSON)
Future<Map<String, dynamic>> _tripHistoryIndex({
  required String role,   // 'driver' | 'passenger'
  required String kind,   // 'lift'   (only supported by backend)
  required String status, // driver: open|history|cancelled|matched
  // passenger: upcoming|history|cancelled|matched
  int page = 1,
}) async {
  final uri = Uri.parse(BASE_URL + 'trip-history').replace(queryParameters: {
    'role': role,
    'kind': kind,
    'status': status,
    'page': page.toString(),
  });

  final response = await makeAuthenticatedRequest(
    uri.toString().replaceFirst(BASE_URL, ''),
  );

  // This returns a JSON object: { data: [...], current_page, last_page, ... }
  final jsonResponse = await handleResponse(response);
  // Ensure map
  return Map<String, dynamic>.from(jsonResponse as Map);
}

/// Low-level details fetch for driver offer
Future<Map<String, dynamic>> _tripHistoryShowDriver({required int offerId}) async {
  final uri = Uri.parse(BASE_URL + 'trip-history/show').replace(queryParameters: {
    'role': 'driver',
    'kind': 'lift',
    'offer_id': offerId.toString(),
  });

  final response = await makeAuthenticatedRequest(
    uri.toString().replaceFirst(BASE_URL, ''),
  );
  return Map<String, dynamic>.from(await handleResponse(response) as Map);
}

/// Low-level details fetch for passenger request
Future<Map<String, dynamic>> _tripHistoryShowPassenger({required int requestId}) async {
  final uri = Uri.parse(BASE_URL + 'trip-history/show').replace(queryParameters: {
    'role': 'passenger',
    'kind': 'lift',
    'request_id': requestId.toString(),
  });

  final response = await makeAuthenticatedRequest(
    uri.toString().replaceFirst(BASE_URL, ''),
  );
  return Map<String, dynamic>.from(await handleResponse(response) as Map);
}

/// ---------- UI adapter (KEEP UI UNCHANGED) ----------
/// Returns exactly what your screen expects from `_getMockData`:
/// { data: [ {start_point, end_point, date_label, price_label, status, matches, ...ids } ], current_page, last_page }
Future<Map<String, dynamic>> tripHistoryForUI({
  required String role,   // 'driver' or 'passenger'
  required String status, // 'matched' | 'open' | 'upcoming' | 'history' | 'cancelled'
  int page = 1,
}) async {
  // Backend supports only 'lift' here.
  final raw = await _tripHistoryIndex(role: role, kind: 'lift', status: status, page: page);

  // 1) reshape list rows: title "A → B" => start_point / end_point
  final List dataList = (raw['data'] as List?) ?? const [];
  List<Map<String, dynamic>> rows = dataList.map<Map<String, dynamic>>((row) {
    final m = (row as Map).map((k, v) => MapEntry(k.toString(), v));
    final title = (m['title'] ?? '').toString();
    final parts = title.split('→');
    final startPoint = parts.isNotEmpty ? parts.first.trim() : '—';
    final endPoint   = parts.length > 1 ? parts.last.trim()  : '—';

    return {
      // keep ids for detail fetch:
      if (m.containsKey('offer_id')) 'offer_id': m['offer_id'],
      if (m.containsKey('request_id')) 'request_id': m['request_id'],
      // UI fields:
      'start_point': startPoint,
      'end_point': endPoint,
      'date_label': (m['date_label'] ?? '—').toString(),
      'price_label': (m['price_label'] ?? '').toString(),
      'status': (m['status'] ?? '').toString(),
      // placeholder; we’ll hydrate for matched tabs
      'matches': <Map<String, dynamic>>[],
    };
  }).toList();

  // 2) For "matched" tabs, hydrate `matches` by calling /trip-history/show per row.
  final bool isMatched = status.toLowerCase() == 'matched';
  if (isMatched && rows.isNotEmpty) {
    final futures = rows.map((r) async {
      if (role == 'driver') {
        final offerId = r['offer_id'];
        if (offerId is int) {
          final det = await _tripHistoryShowDriver(offerId: offerId);
          // passengers => matches[]
          final passengers = (det['passengers'] as List?) ?? const [];
          r['matches'] = passengers.map<Map<String, dynamic>>((p0) {
            final p = p0 as Map<String, dynamic>;
            return {
              'name': (p['name'] ?? 'Passenger').toString(),
              'phone': (p['mobile'] ?? '').toString(),
              'pickup_point': null,
              'dropoff_point': null,
              'vehicle_name': null,
              'vehicle_plate': null,
              'address': null,
              'price': null,
            };
          }).toList();

          // sync header if present
          r['date_label']  = (det['subtitle'] ?? r['date_label'] ?? '—').toString();
          r['price_label'] = (det['price_label'] ?? r['price_label'] ?? '').toString();
        }
      } else {
        // passenger role
        final requestId = r['request_id'];
        if (requestId is int) {
          final det = await _tripHistoryShowPassenger(requestId: requestId);
          final offers = (det['offers'] as List?) ?? const [];
          r['matches'] = offers.map<Map<String, dynamic>>((o0) {
            final o = o0 as Map<String, dynamic>;
            // det.offers[].vehicle is "Make Model • PLATE"
            final vehicle = (o['vehicle'] ?? '').toString();
            String? vehicleName;
            String? vehiclePlate;
            if (vehicle.isNotEmpty) {
              final vp = vehicle.split('•');
              vehicleName = vp.isNotEmpty ? vp.first.trim() : null;
              vehiclePlate = vp.length > 1 ? vp.last.trim() : null;
            }
            return {
              'name': (o['driver_name'] ?? 'Driver').toString(),
              'phone': (o['mobile'] ?? '').toString(),
              'vehicle_name': vehicleName,
              'vehicle_plate': vehiclePlate,
              'address': null,
              'pickup_point': null,
              'dropoff_point': null,
              'price': (o['price_label'] ?? '').toString(),
            };
          }).toList();

          r['date_label'] = (det['subtitle'] ?? r['date_label'] ?? '—').toString();
        }
      }
      return r;
    }).toList();

    rows = await Future.wait(futures);
  }

  // 3) Return envelope in the exact shape your screen expects
  return {
    'data': rows,
    'current_page': raw['current_page'] ?? 1,
    'last_page': raw['last_page'] ?? 1,
  };
}


class PassengerRequest {
  final int id;
  final String mobile;
  final String status; // open, matched, completed, cancelled, etc.
  final String? startCity;
  final String? endCity;
  final double? startLat;
  final double? startLng;
  final double? endLat;
  final double? endLng;

  /// The API `desired_date` mapped to a Date-only value (local midnight).
  final DateTime? desiredDate;

  /// The API `desired_time` mapped to a String (like '09:01:00' or '09:01').
  /// Keep as String for safe round-trip and flexible display. Use the
  /// combined getter `desiredDateTime` when you need an actual DateTime.
  final String? desiredTime;

  /// When the request was created (requested_at) as local DateTime.
  final DateTime? requestedAt;

  PassengerRequest({
    required this.id,
    required this.mobile,
    required this.status,
    this.startCity,
    this.endCity,
    this.startLat,
    this.startLng,
    this.endLat,
    this.endLng,
    this.desiredDate,
    this.desiredTime,
    this.requestedAt,
  });

  /// Combined DateTime when both date and time are available, or if the API
  /// provided `desired_date` as a full ISO datetime it will be returned here.
  DateTime? get desiredDateTime {
    // If desiredDate is null but desiredTime is present -> cannot form DateTime
    if (desiredDate == null && desiredTime == null) return null;

    // If desiredDate contains time (rare case handled in factory) that is returned
    // via desiredDate (as a full DateTime). We prefer that.
    if (desiredDate != null && desiredTime == null) return desiredDate;

    if (desiredDate != null && desiredTime != null) {
      // parse desiredTime string
      final parts = desiredTime!.split(':');
      final hh = int.tryParse(parts.elementAt(0)) ?? 0;
      final mm = parts.length >= 2 ? int.tryParse(parts.elementAt(1)) ?? 0 : 0;
      final ss = parts.length >= 3 ? int.tryParse(parts.elementAt(2)) ?? 0 : 0;
      return DateTime(
        desiredDate!.year,
        desiredDate!.month,
        desiredDate!.day,
        hh,
        mm,
        ss,
      );
    }

    // fallback
    return null;
  }

  factory PassengerRequest.fromMap(Map<String, dynamic> m) {
    double? _d(dynamic v) {
      if (v == null) return null;
      if (v is double) return v;
      if (v is int) return v.toDouble();
      if (v is String) return double.tryParse(v);
      return null;
    }

    int _i(dynamic v) {
      if (v is int) return v;
      if (v is String) return int.tryParse(v) ?? 0;
      if (v is double) return v.toInt();
      return 0;
    }

    DateTime? tryParseIsoToLocal(String? s) {
      if (s == null || s.trim().isEmpty) return null;
      final dt = DateTime.tryParse(s);
      return dt?.toLocal();
    }

    /// Normalize time string to either 'HH:mm' or 'HH:mm:ss' (keeps what API sends)
    String? normalizeTimeString(String? t) {
      if (t == null) return null;
      final s = t.trim();
      if (s.isEmpty) return null;
      // If API returned a full ISO in desired_time (unlikely), try extract time part
      if (s.contains('T')) {
        final afterT = s.split('T').last;
        return afterT.split('Z').first;
      }
      return s;
    }

    DateTime? parsedDesiredDate;
    String? parsedDesiredTime;

    final String? dRaw = m['desired_date']?.toString();
    final String? tRaw = m['desired_time']?.toString();

    if (dRaw != null && dRaw.isNotEmpty) {
      // 1) Try parse desired_date as full ISO datetime
      final iso = tryParseIsoToLocal(dRaw);
      if (iso != null) {
        // If API sent a full datetime, set desiredDate to that DateTime (local).
        // We'll keep the date/time there and also populate desiredTime if API also gave it.
        parsedDesiredDate = DateTime(iso.year, iso.month, iso.day, iso.hour, iso.minute, iso.second).toLocal();
        // prefer desired_time from API if present
        parsedDesiredTime = normalizeTimeString(tRaw) ?? _timeFromDateTime(iso);
      } else {
        // 2) Try parse just the date 'YYYY-MM-DD'
        try {
          final dateOnly = DateTime.parse(dRaw); // parsed as UTC-less local date
          parsedDesiredDate = DateTime(dateOnly.year, dateOnly.month, dateOnly.day); // midnight local
          // combine with time if provided separately
          parsedDesiredTime = normalizeTimeString(tRaw);
        } catch (_) {
          // 3) fallback: leave null
          parsedDesiredDate = null;
          parsedDesiredTime = normalizeTimeString(tRaw);
        }
      }
    } else {
      // desired_date absent: still accept desired_time alone (we keep time string)
      parsedDesiredTime = normalizeTimeString(tRaw);
      parsedDesiredDate = null;
    }

    // requested_at
    final requested = tryParseIsoToLocal(m['requested_at']?.toString());

    return PassengerRequest(
      id: _i(m['id']),
      mobile: (m['mobile'] ?? '').toString(),
      status: (m['status'] ?? 'open').toString(),
      startCity: m['start_city']?.toString(),
      endCity: m['end_city']?.toString(),
      startLat: _d(m['start_lat']),
      startLng: _d(m['start_lng']),
      endLat: _d(m['end_lat']),
      endLng: _d(m['end_lng']),
      desiredDate: parsedDesiredDate,
      desiredTime: parsedDesiredTime,
      requestedAt: requested,
    );
  }

  /// Helper — extract 'HH:mm:ss' (or 'HH:mm') from a DateTime
  static String _timeFromDateTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return ss == '00' ? '$hh:$mm' : '$hh:$mm:$ss';
  }
}


/// GET /my/passenger-requests?status=&page=
/// Returns paginated list of passenger requests for logged-in user.
Future<List<PassengerRequest>> fetchMyPassengerRequests({
  String? status,
  int page = 1,
}) async {
  final qp = <String, String>{
    'page': '$page',
    if (status.validate().isNotEmpty) 'status': status!,
  };

  final query = qp.entries
      .map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}')
      .join('&');

  final path =
  query.isEmpty ? 'my/passenger-requests' : 'my/passenger-requests?$query';

  final resp = await makeAuthenticatedRequest(path);
  final json = await handleResponse(resp);

  List list;
  if (json is List) {
    list = json;
  } else if (json is Map && json['data'] is List) {
    list = json['data'];
  } else {
    list = const [];
  }

  return list
      .whereType<Map>()
      .map((m) => PassengerRequest.fromMap(m.cast<String, dynamic>()))
      .toList();
}


