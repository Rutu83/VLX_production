// ignore_for_file: constant_identifier_names

import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';

const APP_NAME = 'VLX';

const Playstore_URL = '';

const APP_NAME_TAG_LINE = 'CUSTOMER APP';

const DOMAIN_URL = 'https://propertyvlx.in/public/api/';

const BASE_URL = DOMAIN_URL;
const String BASE_IMAGE_URL = 'https://propertyvlx.in/storage/app/public/';

const DEFAULT_LANGUAGE = 'en';

const String GOOGLE_PLACES_API_KEY = 'AIzaSyCrdYHLyxntzdGol8OjAPMVdYSxM2an5zE';


void snackBarMsgShow(BuildContext context) {
  const snackBar = SnackBar(
    content: Text('Registration successful'),
  );
  ScaffoldMessenger.of(context).showSnackBar(snackBar);
}

void snackBarMsgShow2(BuildContext context) {
  const snackBar = SnackBar(
    content: Text('Login successful'),
  );
  ScaffoldMessenger.of(context).showSnackBar(snackBar);
}

void snackBarMsgShow1(BuildContext context) {
  const snackBar = SnackBar(
    content: Text('Registration failed'),
  );
  ScaffoldMessenger.of(context).showSnackBar(snackBar);
}

void snackBarMsgShow3(BuildContext context) {
  const snackBar = SnackBar(
    content: Text('Login failed'),
  );
  ScaffoldMessenger.of(context).showSnackBar(snackBar);
}

Country defaultCountry() {
  return Country(
    phoneCode: '91',
    countryCode: 'IN',
    e164Sc: 91,
    geographic: true,
    level: 1,
    name: 'India',
    example: '8849469980',
    displayName: 'India (IN) [+91]',
    displayNameNoCountryCode: 'India (IN)',
    e164Key: '91-IN-0',
    fullExampleWithPlusSign: '+918849469980',
  );
}

extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }
}
