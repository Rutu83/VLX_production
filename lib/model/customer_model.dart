import 'dart:convert';

class Customer {
  final int id;
  final String name;
  final String? email;
  final String? mobileNo;
  final String status;

  Customer({
    required this.id,
    required this.name,
    this.email,
    this.mobileNo,
    required this.status,
  });

  // Factory constructor to create a Customer from JSON
  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      mobileNo: json['mobile_no'],
      status: json['status'],
    );
  }

  // Method to convert a Customer to a JSON string for storage
  String toJsonString() {
    return jsonEncode({
      'id': id,
      'name': name,
      'email': email,
      'mobile_no': mobileNo,
      'status': status,
    });
  }

  // Factory constructor to create a Customer from a JSON string
  factory Customer.fromJsonString(String jsonString) {
    return Customer.fromJson(jsonDecode(jsonString));
  }
}
