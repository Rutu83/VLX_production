class LoginResponse {
  String? token;
  UserData? data;

  LoginResponse({this.token, this.data});

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      // FIX 1: Use 'access_token' from the API response
      token: json['access_token'],

      // FIX 2: Use the 'customer' object from the API response for user data
      data:
          json['customer'] != null ? UserData.fromJson(json['customer']) : null,
    );
  }
}

class UserData {
  final int? id; // <-- 1. ADD THE ID FIELD
  String? username;
  String? email;
  String? mobileNo;
  String? status;
  String? address;
  String? refferCode;

  UserData({
    this.id, // <-- 2. ADD TO CONSTRUCTOR
    this.username,
    this.email,
    this.mobileNo,
    this.status,
    this.address,
    this.refferCode,
  });

  factory UserData.fromJson(Map<String, dynamic> json) {
    return UserData(
      id: json['id'], // <-- 3. ADD PARSING LOGIC
      username: json['name'], // Your API sends 'name'
      email: json['email'],
      mobileNo: json['mobile_no'],
      status: json['status'],
      address: json['address'],
      refferCode: json['reffer_code'],
    );
  }
}
