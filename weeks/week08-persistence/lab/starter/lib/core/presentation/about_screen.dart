import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

// TODO(lab): Task 5 — convert AboutScreen to a StatefulWidget that loads
// assets/data/about.json once and renders it with a FutureBuilder:
//   - while loading: a CircularProgressIndicator;
//   - on error: the text 'Could not load: <error>';
//   - when loaded: the app name (headlineSmall), the line
//     'Version <version> · released <date>' with the date formatted by
//     DateFormat.yMMMMd() from package:intl, the course and university,
//     and a 'Credits' heading followed by one ListTile per credit
//     (name as title, role as subtitle).
// Read test/core/about_screen_test.dart before you start.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  /// Reads and decodes the bundled JSON file. Use it from your State class.
  // ignore: unused_element
  static Future<Map<String, dynamic>> _load() async {
    final text = await rootBundle.loadString('assets/data/about.json');
    return jsonDecode(text) as Map<String, dynamic>;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: const Center(child: Text('About: not loaded yet')),
    );
  }
}
