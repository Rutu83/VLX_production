import 'package:flutter/material.dart';

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});
  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  String _selectedLanguage = 'English (US)';
  final List<String> _languages = [
    'English (US)',
    'हिन्दी (Hindi)',
    'ગુજરાતી (Gujarati)'
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Language')),
      body: ListView.builder(
        itemCount: _languages.length,
        itemBuilder: (context, index) {
          return RadioListTile<String>(
            title: Text(_languages[index]),
            value: _languages[index],
            groupValue: _selectedLanguage,
            onChanged: (value) => setState(() => _selectedLanguage = value!),
            activeColor: Theme.of(context).primaryColor,
          );
        },
      ),
    );
  }
}
