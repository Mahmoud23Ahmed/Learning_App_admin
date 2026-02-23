import 'package:e_learning_admin/views/admin_dashboard.dart';
import 'package:e_learning_admin/views/users_list_screen.dart';
import 'package:e_learning_admin/views/vedios_screen.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: "https://ocrcstgjpprzytrlafnr.supabase.co",
    anonKey:
        "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9jcmNzdGdqcHByenl0cmxhZm5yIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzAzNzg0MzcsImV4cCI6MjA4NTk1NDQzN30.kz-3CUQuHmuDqbL4fS5yQrtUhYuj84xrG1LcQaB_7Q4",
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      initialRoute: '/',
      debugShowCheckedModeBanner: false,
      routes: {
        '/': (context) => AdminDashboard(),
        '/users': (context) => UsersScreen(),
        '/course': (context) => AdminDashboard(),
        '/video': (context) => AdminDashboard(),
        '/playlist': (context) => AdminDashboard(),
        '/vedioUpload': (context) => VedioUploadScreen(),
      },
    );
  }
}
