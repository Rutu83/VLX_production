// lib/utils/share_helper.dart

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ShareHelper {
  // Your app's package name from the Google Play Store
  static const String _appPackageName = 'com.vlx.vlx';

  // Your app logo asset path
  static const String _appLogoPath =
      'assets/logo.jpg'; // Make sure this path is correct

  /// Shares a link to the app, dynamically including the user's referral code if provided.
  ///
  /// [referralCode] - The user's personal referral code. If null or empty, it will be omitted from the message.
  static Future<void> shareApp({String? referralCode}) async {
    // 1. Define the base message and app link
    const String appLink =
        'https://play.google.com/store/apps/details?id=$_appPackageName';
    String shareText =
        'Discover VLX - The ultimate platform to buy, sell, and rent! 🏡🚗\n\n'
        'I\'m using VLX to find everything from properties and rentals to vehicles and domestic animals. It\'s a great way to connect with the community.\n\n';

    // 2. Conditionally add the referral code to the message
    //    We check if the code is valid and not the 'N/A' placeholder.
    if (referralCode != null &&
        referralCode.isNotEmpty &&
        referralCode != 'N/A') {
      shareText +=
          'Use my referral code when you sign up to get started: *$referralCode*\n\n'; // Using markdown for bold
    }

    // 3. Add the final call-to-action and link
    shareText += 'Check it out and find what you\'re looking for:\n'
        '$appLink';

    // 4. Try to share with the app logo, falling back to text-only if it fails.
    try {
      final ByteData bytes = await rootBundle.load(_appLogoPath);
      final Uint8List list = bytes.buffer.asUint8List();

      final Directory tempDir = await getTemporaryDirectory();
      final File file = await File('${tempDir.path}/logo.jpg').create();
      await file.writeAsBytes(list);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: shareText,
        subject: 'Join me on VLX and use my code!',
      );
    } catch (e) {
      print('Error sharing with image, falling back to text only: $e');
      // If sharing with an image fails, share only the text.
      await Share.share(shareText, subject: 'Join me on VLX and use my code!');
    }
  }
}
