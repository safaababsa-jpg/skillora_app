import 'package:flutter/material.dart';

class VerifyCertificateScreen extends StatelessWidget {
  const VerifyCertificateScreen({super.key , this.code});
  final String? code;
  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: const Text('Certificat')));
}
