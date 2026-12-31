import 'package:flutter/material.dart';

class LiveSessionsScreen extends StatelessWidget {
  const LiveSessionsScreen({super.key , this.courseId});
  final String? courseId;
  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: const Text('Lives')));
}
