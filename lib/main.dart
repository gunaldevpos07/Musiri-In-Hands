import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/business.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/admin_login_screen.dart';
import 'screens/user_home_screen.dart';
import 'services/business_service.dart';
import 'services/cloudinary_service.dart';
import 'services/customer_rating_service.dart';
import 'supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );
  runApp(const MusiriApp());
}

class MusiriApp extends StatefulWidget {
  const MusiriApp({super.key});

  @override
  State<MusiriApp> createState() => _MusiriAppState();
}

class _MusiriAppState extends State<MusiriApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _service = BusinessService(Supabase.instance.client);
  final _cloudinaryService = CloudinaryService(
    cloudName: CloudinaryService.cloudName,
    uploadPreset: CloudinaryService.uploadPreset,
  );
  final _customerRatingService =
      CustomerRatingService(Supabase.instance.client);
  List<Business> businesses = [];
  bool _isLoading = true;
  bool _isAdmin = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final loadedBusinesses = await _service.fetchBusinesses();
      if (!mounted) {
        return;
      }
      setState(() {
        businesses = loadedBusinesses;
        _isLoading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Could not load the database: $error\n\n'
            'For an existing database, run supabase_ratings_and_images_setup.sql '
            'in Supabase SQL Editor. For a new database, run supabase_schema.sql.';
      });
      debugPrint('Supabase load failed: $error');
    }
  }

  Future<String?> _login(String email, String password) async {
    final auth = Supabase.instance.client.auth;
    try {
      await auth.signInWithPassword(
        email: email,
        password: password,
      );
    } on AuthRetryableFetchException catch (error) {
      debugPrint('Supabase login network failure: $error');
      return 'Could not reach Supabase. Check your phone’s internet connection and try again.';
    } on AuthException catch (error) {
      debugPrint('Supabase login rejected: $error');
      if (error.message.toLowerCase().contains('invalid login credentials')) {
        return 'Supabase rejected this email and password. Check that the exact email is registered and reset the password if needed.';
      }
      return 'Supabase sign-in failed: ${error.message}';
    } catch (error) {
      debugPrint('Unexpected Supabase login failure: $error');
      return 'Sign-in failed unexpectedly. Check your connection and try again.';
    }

    bool isAdmin;
    try {
      isAdmin = await _service.isCurrentUserAdmin();
    } on PostgrestException catch (error) {
      debugPrint('Could not verify Supabase admin role: $error');
      await auth.signOut();
      return 'The email and password were accepted, but the app could not verify admin access. Check the user_roles table and its read policy in Supabase.';
    } catch (error) {
      debugPrint('Unexpected admin role verification failure: $error');
      await auth.signOut();
      return 'The email and password were accepted, but admin access could not be verified. Check the Supabase user_roles setup.';
    }

    if (!isAdmin) {
      await auth.signOut();
      return 'The email and password were accepted, but this account is not assigned the admin role in Supabase.';
    }
    if (!mounted) {
      return 'The app is no longer available. Please reopen it and try again.';
    }
    setState(() => _isAdmin = true);
    return null;
  }

  Future<void> _logout() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) {
      setState(() {
        _isAdmin = false;
      });
    }
  }

  Future<void> _addBusiness(Business business) async {
    final created = await _service.createBusiness(business);
    if (mounted) setState(() => businesses = [created, ...businesses]);
  }

  Future<void> _updateBusiness(Business business) async {
    final updated = await _service.updateBusiness(business);
    if (!mounted) return;
    setState(() {
      businesses = businesses
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
    });
  }

  Future<void> _renameBusiness(String id, String name) async {
    final updated = await _service.renameBusiness(id, name);
    if (!mounted) return;
    setState(() {
      businesses = businesses
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
    });
  }

  Future<void> _deleteBusiness(String id) async {
    await _service.deleteBusiness(id);
    if (mounted) {
      setState(() => businesses.removeWhere((item) => item.id == id));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const MaterialApp(
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    if (_loadError != null) {
      return MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off, size: 56),
                  const SizedBox(height: 16),
                  Text(_loadError!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                      onPressed: _loadData, child: const Text('Retry')),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Musiri in Hands',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1D6759),
          surface: const Color(0xFFF6F8F6),
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF6F8F6),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF6F8F6),
          foregroundColor: Color(0xFF18332D),
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: _isAdmin
          ? AdminDashboardScreen(
              businesses: businesses,
              onLogout: _logout,
              onAddBusiness: _addBusiness,
              onUpdateBusiness: _updateBusiness,
              onRenameBusiness: _renameBusiness,
              onDeleteBusiness: _deleteBusiness,
              onUploadBusinessImage: _cloudinaryService.uploadImage,
              onDeleteBusinessImage: _service.deleteBusinessImage,
            )
          : UserHomeScreen(
              businesses: businesses,
              loadMyRating: _customerRatingService.getMyRating,
              submitRating: _customerRatingService.submitRating,
              onRatingSubmitted: _loadData,
              onAdminLogin: () async {
                await _navigatorKey.currentState!.push<bool>(
                  MaterialPageRoute(
                    builder: (_) => AdminLoginScreen(onLogin: _login),
                  ),
                );
              },
            ),
    );
  }
}
