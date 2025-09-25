// This is equivalent to your 'LoginResponse'
import 'package:vlx_property/model/customer_model.dart';

class AuthResponse {
  final String token;
  final Customer customer;

  AuthResponse({required this.token, required this.customer});

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      token: json['access_token'],
      customer: Customer.fromJson(json['customer']),
    );
  }
}
