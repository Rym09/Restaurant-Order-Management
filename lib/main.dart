import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'pages/restaurant_home_page.dart';

// TODO: Replace with your Supabase credentials
const String supabaseUrl = 'https://fahkavgcemutraqvcsjj.supabase.co';
const String supabaseAnonKey = 'sb_publishable_JZorz7V8deu46Z0S9MM3fg_KR-UgrS7';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize locale data for date formatting
  await initializeDateFormatting('fr_FR', null);
  
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Restaurant Manager',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
        useMaterial3: true,
      ),
      home: const RestaurantHomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}