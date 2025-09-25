// lib/screens/category_detail_screen.dart

import 'package:flutter/material.dart';

class CategoryDetailScreen extends StatelessWidget {
  final String categoryTitle;

  const CategoryDetailScreen({super.key, required this.categoryTitle});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(categoryTitle),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Center(
        child: Text(
          'This is the $categoryTitle page.',
          style: const TextStyle(fontSize: 22, color: Colors.black54),
        ),
      ),
    );
  }
}
