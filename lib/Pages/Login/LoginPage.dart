import 'dart:convert';
import 'package:flutter/material.dart';

import '../../Utils/AppUtils.dart';
import '../../Utils/NetworkUtils.dart';
import '../HomePage.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {

  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;
  bool _obscurePass = true;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _login() async {
    debugPrint("🔵 ===== LOGIN STARTED =====");

    if (!_formKey.currentState!.validate()) {
      debugPrint("❌ Form validation failed");
      return;
    }

    setState(() => _loading = true);

    Map<String, String> requestData = {
      'email': _usernameCtrl.text.trim(),
      'password': _passwordCtrl.text,
    };

    debugPrint("📤 REQUEST URL: ${NetworkUtils.LOGIN_URL}");
    debugPrint("📤 REQUEST BODY: $requestData");

    try {
      final response = await NetworkUtils.post(
        NetworkUtils.LOGIN_URL,
        body: requestData,
      );

      // 🔥 FULL RESPONSE DEBUG
      debugPrint("📥 ===== RESPONSE RECEIVED =====");
      debugPrint("📥 STATUS CODE: ${response.statusCode}");
      debugPrint("📥 REASON: ${response.reasonPhrase}");
      debugPrint("📥 HEADERS: ${response.headers}");
      debugPrint("📥 BODY: ${response.body}");

      if (response.statusCode == 200) {
        debugPrint("✅ Status 200 - Success");

        final decoded = jsonDecode(response.body);
        debugPrint("✅ JSON decoded");

        final token = decoded['data']['token'] as String;
        debugPrint("🔑 TOKEN: $token");

        final user = decoded['data']['user'];
        debugPrint("👤 USER OBJECT: $user");

        final userId = user['id'];
        final userName = user['name'];
        final email = user['email'];
        final emailVerified = user['email_verified_at'];

        debugPrint("🆔 USER ID: $userId");
        debugPrint("📛 NAME: $userName");
        debugPrint("📧 EMAIL: $email");
        debugPrint("✔ VERIFIED: $emailVerified");

        // Save token
        await AppUtil.setToken(token);
        debugPrint("💾 Token saved");

        // Navigate
        debugPrint("➡ Navigating to HomePage");
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomePage()),
        );

      } else {
        debugPrint("❌ Login failed with status: ${response.statusCode}");

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Login failed (${response.statusCode}): ${response.reasonPhrase}",
            ),
          ),
        );
      }
    } catch (e, stacktrace) {
      debugPrint("🚨 EXCEPTION: $e");
      debugPrint("📍 STACKTRACE: $stacktrace");

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      debugPrint("🔄 ===== LOGIN FINISHED =====");
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white, Colors.black54],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Container(
                width: 350,
                padding: const EdgeInsets.all(30.0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30.0),
                  color: Colors.white70,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 20,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.black54.withOpacity(0.2),
                      child: Icon(Icons.person, size: 60),
                    ),
                    SizedBox(height: 30),

                    TextFormField(
                      controller: _usernameCtrl,
                      decoration: InputDecoration(
                        prefixIcon: Icon(Icons.email),
                        hintText: 'Email ID',
                      ),
                      validator: (v) =>
                      (v == null || v.trim().isEmpty)
                          ? 'Enter Email'
                          : null,
                    ),
                    SizedBox(height: 20),

                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: _obscurePass,
                      decoration: InputDecoration(
                        prefixIcon: Icon(Icons.lock),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePass
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () =>
                              setState(() => _obscurePass = !_obscurePass),
                        ),
                        hintText: 'Password',
                      ),
                      validator: (v) =>
                      v == null || v.isEmpty
                          ? 'Enter password'
                          : null,
                    ),
                    SizedBox(height: 60),

                    ElevatedButton(
                      onPressed: _login,
                      child: Text('LOGIN'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}