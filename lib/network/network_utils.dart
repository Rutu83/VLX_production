import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:nb_utils/nb_utils.dart' as nb;
import 'package:vlx_property/main.dart';
import 'package:vlx_property/screens/auth/login.dart';
import 'package:vlx_property/utils/common.dart';
import 'package:vlx_property/utils/configs.dart';

// UPDATED: Refined this function to be more specific.
Map<String, String> buildHeaderTokens(
    {bool isJsonRequest = true, Map? extraKeys}) {
  extraKeys ??= {};
  Map<String, String> header = {
    HttpHeaders.cacheControlHeader: 'no-cache',
    'Access-Control-Allow-Headers': '*',
    'Access-Control-Allow-Origin': '*',
  };

  if (appStore.isLoggedIn) {
    header.putIfAbsent(
        HttpHeaders.authorizationHeader, () => 'Bearer ${appStore.token}');
  }

  // UPDATED: Only add Content-Type for JSON requests.
  // Multipart requests set their own content type, so we should not interfere.
  if (isJsonRequest) {
    header.putIfAbsent(
        HttpHeaders.contentTypeHeader, () => 'application/json; charset=utf-8');
  }

  header.putIfAbsent(
      HttpHeaders.acceptHeader, () => 'application/json; charset=utf-8');

  nb.log('Headers: ${jsonEncode(header)}');
  return header;
}

Uri buildBaseUrl(String endPoint) {
  Uri url = Uri.parse(endPoint);
  if (!endPoint.startsWith('http')) url = Uri.parse('$BASE_URL$endPoint');
  nb.log('URL: ${url.toString()}');
  return url;
}

// UPDATED: Improved error handling in the refresh token function.
Future<String> refreshToken() async {
  if (!await nb.isNetworkAvailable()) throw nb.errorInternetNotAvailable;

  final currentToken = appStore.token;
  if (currentToken.isEmptyOrNull) {
    // If there's no token, we can't refresh. This is an unrecoverable state.
    throw Exception('No token available to refresh.');
  }

  try {
    final response = await http.post(
      Uri.parse('${BASE_URL}customer/refresh'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $currentToken',
      },
    );

    // UPDATED: Handle the specific case where the refresh token itself is invalid.
    if (response.statusCode == 401 || response.statusCode == 403) {
      nb.log(
          'Refresh token failed. Server rejected the token. This session is unrecoverable.');
      throw Exception('Refresh token was rejected by the server.');
    }

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final newAccessToken = data['access_token'];
      if (newAccessToken != null && newAccessToken.isNotEmpty) {
        await appStore.setToken(newAccessToken);
        nb.log('Token successfully refreshed.');
        return newAccessToken;
      } else {
        throw Exception(
            'Server responded with 200 but did not provide a new access token.');
      }
    } else {
      nb.log(
          'Refresh token attempt failed with status: ${response.statusCode}, body: ${response.body}');
      throw Exception(
          'Failed to refresh token with status code ${response.statusCode}.');
    }
  } on SocketException catch (e) {
    nb.log('Network error during token refresh: $e');
    throw nb
        .errorInternetNotAvailable; // Let the UI handle this as a network error
  } catch (e) {
    nb.log('An exception occurred during token refresh: $e');
    rethrow; // Re-throw the specific exception
  }
}

Future<http.Response> buildHttpResponse(
  String endPoint, {
  nb.HttpMethodType method = nb.HttpMethodType.GET,
  Map? request,
}) async {
  if (!await nb.isNetworkAvailable()) throw nb.errorInternetNotAvailable;

  // UPDATED: Pass the correct flag to buildHeaderTokens
  var headers = buildHeaderTokens(isJsonRequest: true);
  Uri url = buildBaseUrl(endPoint);
  http.Response response;

  nb.log('Request Body ($method): ${jsonEncode(request)}');
  try {
    if (method == nb.HttpMethodType.POST) {
      response =
          await http.post(url, body: jsonEncode(request), headers: headers);
    } else if (method == nb.HttpMethodType.DELETE) {
      response = await http.delete(url, headers: headers);
    } else if (method == nb.HttpMethodType.PUT) {
      response =
          await http.put(url, body: jsonEncode(request), headers: headers);
    } else {
      response = await http.get(url, headers: headers);
    }
  } on SocketException catch (e) {
    nb.log('SocketException: $e');
    throw nb.errorInternetNotAvailable;
  } catch (e) {
    nb.log('Error in buildHttpResponse: $e');
    throw nb.errorSomethingWentWrong;
  }

  nb.log('Response (${method.name}) ${response.statusCode}: ${response.body}');
  return response;
}

// No changes here, this function is perfect.
void forceLogoutAndRedirect(
    {String message = "Your session has expired. Please log in again."}) async {
  nb.log("Force logout triggered. Message: $message");

  // --- THIS IS THE FIX ---
  // Instead of manually clearing each field, call the centralized logout method
  // from our new AppStore. It handles everything correctly.
  await appStore.logout();

  // You can still set other global state like loading flags if needed
  appStore.setLoading(false);

  // The navigation logic remains the same
  final BuildContext? context = navigatorKey.currentContext;

  if (context != null && context.mounted) {
    nb.toast(message,
        bgColor: Colors.red,
        textColor: Colors.white,
        length: nb.Toast.LENGTH_LONG);

    // This correctly removes all previous screens and pushes the LoginScreen
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  } else {
    nb.log(
        "Error: Could not redirect to login page. Navigator context is null.");
  }
}

// No changes needed here.
Future handleResponse(http.Response response,
    {bool isLoginRequest = false}) async {
  if (!await nb.isNetworkAvailable()) throw nb.errorInternetNotAvailable;

  if (response.statusCode == 401 && !isLoginRequest) {}

  if (response.statusCode.isSuccessful()) {
    return jsonDecode(response.body);
  } else {
    try {
      var body = jsonDecode(response.body);
      if (body['errors'] != null && body['errors'] is Map) {
        String errorMessage = (body['errors'] as Map)
            .entries
            .map((e) => '- ${e.value[0]}')
            .join('\n');
        throw 'Please correct the following issues:\n$errorMessage';
      }
      throw parseHtmlString(body['message'] ?? nb.errorSomethingWentWrong);
    } on Exception catch (e) {
      nb.log('Error parsing failed response: $e');
      if (e is String) rethrow;
      throw nb.errorSomethingWentWrong;
    }
  }
}

// UPDATED: Completely rewritten logic for robustness
Future<http.Response> makeAuthenticatedRequest(
  String endPoint, {
  nb.HttpMethodType method = nb.HttpMethodType.GET,
  Map? request,
}) async {
  var response =
      await buildHttpResponse(endPoint, method: method, request: request);

  if (response.statusCode == 401) {
    nb.log('Token expired for JSON request. Attempting to refresh...');
    try {
      await refreshToken();
      nb.log('Token refreshed. Retrying original request.');
      // Retry the request with the new token
      response =
          await buildHttpResponse(endPoint, method: method, request: request);
    } catch (e) {
      nb.log(
          'Failed to refresh token or retry request. This is a critical session failure. Error: $e');
      forceLogoutAndRedirect();
    }
  }
  return response;
}

Future<http.MultipartRequest> getMultiPartRequest(String endPoint,
    {String method = 'POST'}) async {
  String url = buildBaseUrl(endPoint).toString();
  return http.MultipartRequest(method, Uri.parse(url));
}

// UPDATED: Completely rewritten logic for robustness, especially for file uploads.
Future<http.Response> makeAuthenticatedMultipartRequest(
  String endPoint, {
  required Map<String, String> fields,
  List<http.MultipartFile> files = const [],
  String httpMethod = 'POST',
}) async {
  // This is the core function to send the multipart request
  Future<http.Response> _sendRequest() async {
    try {
      var request = await getMultiPartRequest(endPoint, method: httpMethod);
      request.fields.addAll(fields);
      request.files.addAll(files);
      // UPDATED: Pass `isJsonRequest: false` so it doesn't add the wrong Content-Type
      request.headers.addAll(buildHeaderTokens(isJsonRequest: false));

      var streamedResponse = await request.send();
      return await http.Response.fromStream(streamedResponse);
    } on SocketException catch (e) {
      nb.log('Network error during multipart upload: $e');
      // This is a temporary network error, not a session error. Let the UI handle it.
      throw nb.errorInternetNotAvailable;
    } on Exception catch (e) {
      nb.log('An unexpected error occurred during multipart upload: $e');
      // Another generic error. Let the UI show a "try again" message.
      throw nb.errorSomethingWentWrong;
    }
  }

  var response = await _sendRequest();

  if (response.statusCode == 401) {
    nb.log('Token expired for multipart request. Attempting to refresh...');
    try {
      await refreshToken();
      nb.log('Token refreshed. Retrying multipart request.');
      // Retry the request with the new token
      response = await _sendRequest();
    } catch (e) {
      nb.log(
          'Failed to refresh token or retry multipart request. This is a critical session failure. Error: $e');
      // THIS is the only place we should force a logout.
      forceLogoutAndRedirect();
    }
  }
  return response;
}
