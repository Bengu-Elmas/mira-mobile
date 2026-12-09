import 'package:flutter/material.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Log In')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Enter your mobile number',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          const TextField(
            keyboardType: TextInputType.phone,
            autofillHints: [AutofillHints.telephoneNumber],
            decoration: InputDecoration(
              labelText: 'Mobile phone number',
              hintText: '+90 5XX XXX XX XX',
              prefixIcon: Icon(Icons.phone_outlined),
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}