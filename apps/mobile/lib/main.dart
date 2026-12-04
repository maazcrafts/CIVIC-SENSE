import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'services/auth_service.dart';
import 'services/secure_auth_storage.dart';

const String _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const String _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

const Color civicNavy = Color(0xFF10213B);
const Color civicTeal = Color(0xFF118A87);
const Color civicMint = Color(0xFFE7F5F3);
const Color civicBackground = Color(0xFFF8FBFA);
const Color civicGold = Color(0xFFE9A23B);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (_supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty || _apiBaseUrl.isEmpty) {
    runApp(const MissingConfigurationApp());
    return;
  }

  try {
    await Supabase.initialize(
      url: _supabaseUrl,
      anonKey: _supabaseAnonKey,
      authOptions: FlutterAuthClientOptions(
        autoRefreshToken: true,
        localStorage: SecureAuthStorage(),
      ),
    );
    runApp(const CivicSenseApp());
  } catch (_) {
    runApp(const StartupErrorApp());
  }
}

class CivicSenseApp extends StatelessWidget {
  const CivicSenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CIVIC SENSE',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: civicBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: civicTeal,
          primary: civicTeal,
          secondary: civicGold,
          surface: Colors.white,
        ),
        fontFamily: 'Roboto',
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 17,
          ),
          hintStyle: const TextStyle(color: Color(0xFF929BA6), fontSize: 14),
          prefixIconColor: const Color(0xFF647386),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xFFDCE4E5)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xFFDCE4E5)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: civicTeal, width: 1.5),
          ),
        ),
      ),
      home: const AuthFlowListener(child: SplashScreen()),
    );
  }
}

class MissingConfigurationApp extends StatelessWidget {
  const MissingConfigurationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _ConfigurationMessage(
        title: 'CIVIC SENSE setup required',
        message:
            'Run the app with SUPABASE_URL, SUPABASE_ANON_KEY and API_BASE_URL '
            'configured using --dart-define. Do not use a Supabase service-role key in the app.',
      ),
    );
  }
}

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _ConfigurationMessage(
        title: 'Unable to start CIVIC SENSE',
        message:
            'The authentication service could not be initialized. Check the '
            'Supabase URL and publishable/anon key, then restart the app.',
      ),
    );
  }
}

class _ConfigurationMessage extends StatelessWidget {
  const _ConfigurationMessage({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: civicBackground,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CivicLogo(size: 84),
              const SizedBox(height: 24),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: civicNavy,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF657181),
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class AuthFlowListener extends StatefulWidget {
  const AuthFlowListener({super.key, required this.child});

  final Widget child;

  @override
  State<AuthFlowListener> createState() => _AuthFlowListenerState();
}

class _AuthFlowListenerState extends State<AuthFlowListener> {
  StreamSubscription<AuthState>? _subscription;
  bool _handlingEvent = false;

  @override
  void initState() {
    super.initState();
    _subscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) => _handleAuthEvent(data),
    );
  }

  Future<void> _handleAuthEvent(AuthState data) async {
    if (!mounted || _handlingEvent) return;

    if (data.event == AuthChangeEvent.passwordRecovery) {
      _handlingEvent = true;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const UpdatePasswordScreen()),
      );
      _handlingEvent = false;
      return;
    }

    final provider = data.session?.user.appMetadata['provider'];
    if (data.event == AuthChangeEvent.signedIn && provider == 'google') {
      _handlingEvent = true;
      try {
        final profile = await AuthService.syncProfile();
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => HomeScreen(initialProfile: profile)),
          (route) => false,
        );
      } on AuthFlowException catch (error) {
        if (!mounted) return;
        if (error.message.contains('mobile number is missing') ||
            error.message.contains('Registration details are missing')) {
          final user = data.session!.user;
          final metadata = user.userMetadata ?? <String, dynamic>{};
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => CompleteProfileScreen(
                initialName: (metadata['full_name'] ?? metadata['name'] ?? '').toString(),
              ),
            ),
            (route) => false,
          );
        } else {
          _showMessage(context, error.message);
        }
      } finally {
        _handlingEvent = false;
      }
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      final next = AuthService.isSignedIn
          ? const HomeScreen()
          : const OnboardingScreen();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => next),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CivicLogo(size: 112),
            SizedBox(height: 22),
            Text(
              'CIVIC SENSE',
              style: TextStyle(
                color: civicNavy,
                fontSize: 27,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CivicLogo extends StatelessWidget {
  const CivicLogo({super.key, this.size = 92});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: civicMint,
        borderRadius: BorderRadius.circular(size * .27),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.location_city_rounded, size: size * .62, color: civicTeal),
          Positioned(
            right: size * .13,
            bottom: size * .16,
            child: Icon(Icons.location_on, size: size * .34, color: civicGold),
          ),
        ],
      ),
    );
  }
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  final List<_OnboardingContent> _slides = const [
    _OnboardingContent(
      title: 'Report civic issues\nin a few taps',
      description:
          'Spotted a pothole, overflowing garbage, or a broken streetlight? '
          'Share the location and tell us what happened.',
      icon: Icons.add_a_photo_outlined,
      accent: civicTeal,
    ),
    _OnboardingContent(
      title: 'Track every update',
      description:
          'Follow your complaint from submission to resolution with a clear '
          'status and progress history.',
      icon: Icons.track_changes_rounded,
      accent: civicNavy,
    ),
    _OnboardingContent(
      title: 'Help improve your city',
      description:
          'Your reports help local teams understand what needs attention '
          'and where it matters most.',
      icon: Icons.location_city_rounded,
      accent: civicGold,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _continue() {
    if (_page < _slides.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  void _skip() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 22),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _skip,
                  child: const Text('Skip', style: TextStyle(color: civicNavy)),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (value) => setState(() => _page = value),
                  itemBuilder: (context, index) {
                    final item = _slides[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Center(
                            child: CivicIllustration(
                              icon: item.icon,
                              accent: item.accent,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          item.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: civicNavy,
                            fontSize: 25,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          item.description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF657181),
                            fontSize: 14,
                            height: 1.55,
                          ),
                        ),
                        const SizedBox(height: 28),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _slides.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _page == index ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _page == index
                          ? civicTeal
                          : const Color(0xFFD4DEDE),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                label: _page == _slides.length - 1 ? 'Get started' : 'Next',
                icon: Icons.arrow_forward_rounded,
                onPressed: _continue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingContent {
  const _OnboardingContent({
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color accent;
}

class CivicIllustration extends StatelessWidget {
  const CivicIllustration({
    super.key,
    required this.icon,
    required this.accent,
  });

  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 260,
            height: 235,
            decoration: BoxDecoration(
              color: civicMint,
              borderRadius: BorderRadius.circular(130),
            ),
          ),
          Positioned(
            bottom: 25,
            left: 12,
            child: Icon(
              Icons.park_rounded,
              size: 72,
              color: civicTeal.withOpacity(.35),
            ),
          ),
          Positioned(
            bottom: 22,
            right: 12,
            child: Icon(
              Icons.park_rounded,
              size: 84,
              color: civicTeal.withOpacity(.28),
            ),
          ),
          Positioned(
            top: 36,
            child: Icon(
              Icons.location_city_rounded,
              size: 150,
              color: civicNavy.withOpacity(.88),
            ),
          ),
          Positioned(
            top: 75,
            right: 70,
            child: Icon(Icons.location_on, size: 62, color: civicGold),
          ),
          Positioned(
            bottom: 35,
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: civicNavy.withOpacity(.10),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(icon, size: 56, color: accent),
            ),
          ),
        ],
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.signInWithPassword(
        email: _email.text,
        password: _password.text,
      );
      final profile = await AuthService.syncProfile();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => HomeScreen(initialProfile: profile)),
        (route) => false,
      );
    } on AuthFlowException catch (error) {
      if (mounted) _showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _googleLogin() async {
    setState(() => _loading = true);
    try {
      await AuthService.signInWithGoogle();
    } on AuthFlowException catch (error) {
      if (mounted) _showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 28),
          const Center(child: CivicLogo(size: 76)),
          const SizedBox(height: 22),
          const Text(
            'Welcome Back!',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: civicNavy,
              fontSize: 25,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Log in with your email address and password.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF657181), height: 1.45),
          ),
          const SizedBox(height: 30),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    hintText: 'Email address',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                  validator: _validateEmail,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  decoration: InputDecoration(
                    hintText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(_obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                    ),
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Enter your password'
                      : null,
                  onFieldSubmitted: (_) => _login(),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _loading
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ForgotPasswordScreen(initialEmail: _email.text),
                        ),
                      ),
              child: const Text('Forgot password?'),
            ),
          ),
          const SizedBox(height: 8),
          PrimaryButton(
            label: 'Log In',
            loading: _loading,
            onPressed: _loading ? null : _login,
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _loading ? null : _googleLogin,
            icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
            label: const Text('Continue with Google'),
            style: OutlinedButton.styleFrom(
              foregroundColor: civicNavy,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
            ),
          ),
          const SizedBox(height: 22),
          Center(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text("Don't have an account? "),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const CreateAccountScreen(),
                            ),
                          ),
                  child: const Text(
                    'Sign Up',
                    style: TextStyle(
                      color: civicTeal,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final mobileNumber = '+91' + _mobile.text.trim();
    try {
      await AuthService.requestSignupOtp(
        fullName: _name.text.trim(),
        mobileNumber: mobileNumber,
        email: _email.text.trim(),
        password: _password.text,
      );
      if (!mounted) return;
      if (AuthService.isSignedIn) {
        final profile = await AuthService.syncProfile();
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => HomeScreen(initialProfile: profile)),
          (route) => false,
        );
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OtpVerificationScreen(
            email: _email.text.trim().toLowerCase(),
            flow: AuthFlow.signup,
            fullName: _name.text.trim(),
            mobileNumber: mobileNumber,
          ),
        ),
      );
    } on AuthFlowException catch (error) {
      if (mounted) _showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBack: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 28),
          const Text(
            'Create an Account',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: civicNavy,
              fontSize: 25,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Create your citizen account with a secure password and email verification.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF657181), height: 1.45),
          ),
          const SizedBox(height: 28),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  maxLength: 120,
                  decoration: const InputDecoration(
                    hintText: 'Full name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                    counterText: '',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().length < 2) {
                      return 'Enter your full name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 13),
                TextFormField(
                  controller: _mobile,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: const InputDecoration(
                    hintText: '10-digit mobile number',
                    prefixText: '+91  ',
                    prefixIcon: Icon(Icons.call_outlined),
                  ),
                  validator: (value) {
                    if (value == null || !RegExp(r'^[6-9][0-9]{9}$').hasMatch(value)) {
                      return 'Enter a valid 10-digit Indian mobile number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 13),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    hintText: 'Email address',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                  validator: _validateEmail,
                ),
                const SizedBox(height: 13),
                TextFormField(
                  controller: _password,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: InputDecoration(
                    hintText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(_obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                    ),
                  ),
                  validator: (value) => value == null || value.length < 8
                      ? 'Use at least 8 characters'
                      : null,
                ),
                const SizedBox(height: 13),
                TextFormField(
                  controller: _confirmPassword,
                  obscureText: _obscureConfirmPassword,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: 'Confirm password',
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                      icon: Icon(_obscureConfirmPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                    ),
                  ),
                  validator: (value) => value != _password.text
                      ? 'Passwords do not match'
                      : null,
                  onFieldSubmitted: (_) => _createAccount(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Your mobile number is profile information only. No SMS or phone verification is used.',
            style: TextStyle(color: Color(0xFF778391), fontSize: 11, height: 1.4),
          ),
          const SizedBox(height: 22),
          PrimaryButton(
            label: 'Create Account',
            loading: _loading,
            onPressed: _loading ? null : _createAccount,
          ),
          const SizedBox(height: 18),
          Center(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Already have an account? '),
                TextButton(
                  onPressed: _loading ? null : () => Navigator.of(context).pop(),
                  child: const Text(
                    'Log In',
                    style: TextStyle(
                      color: civicTeal,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum AuthFlow { signup, login }

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({
    super.key,
    required this.email,
    required this.flow,
    this.fullName,
    this.mobileNumber,
  });

  final String email;
  final AuthFlow flow;
  final String? fullName;
  final String? mobileNumber;

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  Timer? _timer;
  int _resendSeconds = 30;
  bool _loading = false;
  bool _verified = false;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _resendSeconds = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _resendCode() async {
    if (_loading || _resendSeconds > 0 || _verified) return;
    setState(() => _loading = true);
    try {
      if (widget.flow == AuthFlow.signup) {
        await AuthService.resendSignupOtp(email: widget.email);
      } else {
        await AuthService.resendLoginOtp(email: widget.email);
      }
      if (mounted) {
        _startCooldown();
        _showMessage(context, 'A new verification code has been requested.');
      }
    } on AuthFlowException catch (error) {
      if (mounted) _showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyOrRetrySetup() async {
    if (_loading) return;
    if (!_verified && !_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      if (!_verified) {
        await AuthService.verifyEmailOtp(
          email: widget.email,
          token: _code.text.trim(),
        );
        if (!mounted) return;
        setState(() => _verified = true);
      }

      final profile = await AuthService.syncProfile();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => HomeScreen(initialProfile: profile)),
        (route) => false,
      );
    } on AuthFlowException catch (error) {
      if (mounted) _showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSignup = widget.flow == AuthFlow.signup;
    return AuthScaffold(
      showBack: !_verified,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 38),
          const Center(
            child: CircleAvatar(
              radius: 54,
              backgroundColor: civicMint,
              child: Icon(
                Icons.mark_email_read_outlined,
                size: 58,
                color: civicTeal,
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            _verified ? 'Email Verified' : 'Check Your Email',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: civicNavy,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _verified
                ? 'Your email is verified. Finish setting up your secure account.'
                : 'Enter the 6-digit code sent to',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF657181), height: 1.45),
          ),
          const SizedBox(height: 6),
          Text(
            widget.email,
            textAlign: TextAlign.center,
            style: const TextStyle(color: civicNavy, fontWeight: FontWeight.w800),
          ),
          if (!_verified) ...[
            const SizedBox(height: 30),
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _code,
                autofocus: true,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                autofillHints: const [AutofillHints.oneTimeCode],
                maxLength: 6,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                style: const TextStyle(
                  color: civicNavy,
                  fontSize: 25,
                  letterSpacing: 12,
                  fontWeight: FontWeight.w800,
                ),
                decoration: const InputDecoration(
                  hintText: '------',
                  counterText: '',
                  contentPadding: EdgeInsets.symmetric(vertical: 18),
                ),
                validator: (value) =>
                    value == null || !RegExp(r'^[0-9]{6}$').hasMatch(value)
                        ? 'Enter the 6-digit code'
                        : null,
                onFieldSubmitted: (_) => _verifyOrRetrySetup(),
              ),
            ),
            const SizedBox(height: 15),
            Center(
              child: TextButton(
                onPressed: _resendSeconds == 0 && !_loading
                    ? _resendCode
                    : null,
                child: Text(
                  _resendSeconds == 0
                      ? 'Resend code'
                      : 'Resend code in $_resendSeconds seconds',
                  style: const TextStyle(
                    color: civicTeal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 28),
            const Icon(Icons.verified_rounded, color: civicTeal, size: 42),
            const SizedBox(height: 12),
            const Text(
              'Your verification is complete. If profile setup was interrupted, retry it below.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF657181), height: 1.45),
            ),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: _verified
                ? 'Retry account setup'
                : isSignup
                    ? 'Verify and create account'
                    : 'Verify and log in',
            loading: _loading,
            onPressed: _loading ? null : _verifyOrRetrySetup,
          ),
        ],
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialProfile});

  final Map<String, dynamic>? initialProfile;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _profile;
  bool _loading = false;
  String? _profileError;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
    if (_profile == null) _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _profileError = null;
    });
    try {
      Map<String, dynamic> profile;
      try {
        profile = await AuthService.getProfile();
      } on AuthFlowException {
        // A prior login may have succeeded just before profile sync was
        // interrupted. Retry the idempotent sync using the restored JWT.
        profile = await AuthService.syncProfile();
      }
      if (mounted) setState(() => _profile = profile);
    } on AuthFlowException catch (error) {
      if (mounted) setState(() => _profileError = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    setState(() => _loading = true);
    try {
      await AuthService.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (_) {
      if (mounted) {
        _showMessage(context, 'Could not complete logout. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _profile?['full_name'] as String? ?? 'Citizen';
    final email = _profile?['email'] as String? ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'CIVIC SENSE',
          style: TextStyle(
            color: civicNavy,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Log out',
            onPressed: _loading ? null : _logout,
            icon: const Icon(Icons.logout_rounded, color: civicNavy),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadProfile,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const CivicLogo(size: 76),
            const SizedBox(height: 24),
            Text(
              'Welcome, $name',
              style: const TextStyle(
                color: civicNavy,
                fontSize: 25,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              email,
              style: const TextStyle(color: Color(0xFF657181)),
            ),
            const SizedBox(height: 24),
            if (_loading) const LinearProgressIndicator(color: civicTeal),
            if (_profileError != null) ...[
              Text(
                _profileError!,
                style: const TextStyle(color: Colors.red),
              ),
              TextButton(
                onPressed: _loadProfile,
                child: const Text('Retry'),
              ),
            ],
            const Text(
              'Your account is authenticated.',
              style: TextStyle(
                color: civicTeal,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Complaint reporting and tracking will be connected after the authentication flow is verified.',
              style: TextStyle(color: Color(0xFF657181), height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}



class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key, this.initialName = ''});

  final String initialName;

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  final _mobile = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    super.dispose();
  }

  Future<void> _complete() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final profile = await AuthService.syncProfile(
        fullName: _name.text.trim(),
        mobileNumber: '+91' + _mobile.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => HomeScreen(initialProfile: profile)),
        (route) => false,
      );
    } on AuthFlowException catch (error) {
      if (mounted) _showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 40),
          const Center(child: CivicLogo(size: 76)),
          const SizedBox(height: 24),
          const Text(
            'Complete your profile',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: civicNavy,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Add your name and mobile number to finish setting up your citizen account.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF657181), height: 1.5),
          ),
          const SizedBox(height: 26),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Full name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (value) => value == null || value.trim().length < 2
                      ? 'Enter your full name'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _mobile,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: const InputDecoration(
                    hintText: '10-digit mobile number',
                    prefixText: '+91  ',
                    prefixIcon: Icon(Icons.call_outlined),
                  ),
                  validator: (value) =>
                      value == null || !RegExp(r'^[6-9][0-9]{9}
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  bool _loading = false;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _sendResetEmail() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.requestPasswordReset(email: _email.text);
      if (mounted) setState(() => _sent = true);
    } on AuthFlowException catch (error) {
      if (mounted) _showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBack: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 42),
          const Center(child: CivicLogo(size: 76)),
          const SizedBox(height: 24),
          const Text(
            'Reset your password',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: civicNavy,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _sent
                ? 'If an account exists for this email, a password reset link has been sent.'
                : 'Enter your account email. We will send you a secure reset link.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF657181), height: 1.5),
          ),
          const SizedBox(height: 28),
          if (!_sent) ...[
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  hintText: 'Email address',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
                validator: _validateEmail,
              ),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Send reset link',
              loading: _loading,
              onPressed: _loading ? null : _sendResetEmail,
            ),
          ] else
            PrimaryButton(
              label: 'Back to login',
              onPressed: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
  }
}

class UpdatePasswordScreen extends StatefulWidget {
  const UpdatePasswordScreen({super.key});

  @override
  State<UpdatePasswordScreen> createState() => _UpdatePasswordScreenState();
}

class _UpdatePasswordScreenState extends State<UpdatePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _loading = false;

  @override
  void dispose() {
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _updatePassword() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.updatePassword(password: _password.text);
      final profile = await AuthService.syncProfile();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => HomeScreen(initialProfile: profile)),
        (route) => false,
      );
    } on AuthFlowException catch (error) {
      if (mounted) _showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 42),
          const Center(child: CivicLogo(size: 76)),
          const SizedBox(height: 24),
          const Text(
            'Choose a new password',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: civicNavy,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 26),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _password,
                  obscureText: _obscurePassword,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: InputDecoration(
                    hintText: 'New password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(_obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                    ),
                  ),
                  validator: (value) => value == null || value.length < 8
                      ? 'Use at least 8 characters'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirmPassword,
                  obscureText: _obscureConfirmPassword,
                  decoration: InputDecoration(
                    hintText: 'Confirm new password',
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                      icon: Icon(_obscureConfirmPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                    ),
                  ),
                  validator: (value) => value != _password.text
                      ? 'Passwords do not match'
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          PrimaryButton(
            label: 'Update password',
            loading: _loading,
            onPressed: _loading ? null : _updatePassword,
          ),
        ],
      ),
    );
  }
}

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.child,
    this.showBack = false,
  });

  final Widget child;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (showBack)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: civicTeal,
          foregroundColor: Colors.white,
          disabledBackgroundColor: civicTeal.withOpacity(.55),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 21,
                height: 21,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label),
                  if (icon != null) ...[
                    const SizedBox(width: 8),
                    Icon(icon, size: 19),
                  ],
                ],
              ),
      ),
    );
  }
}

String? _validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty ||
      !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
    return 'Enter a valid email address';
  }
  return null;
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}
).hasMatch(value)
                          ? 'Enter a valid 10-digit Indian mobile number'
                          : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          PrimaryButton(
            label: 'Continue',
            loading: _loading,
            onPressed: _loading ? null : _complete,
          ),
        ],
      ),
    );
  }
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  bool _loading = false;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _sendResetEmail() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.requestPasswordReset(email: _email.text);
      if (mounted) setState(() => _sent = true);
    } on AuthFlowException catch (error) {
      if (mounted) _showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBack: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 42),
          const Center(child: CivicLogo(size: 76)),
          const SizedBox(height: 24),
          const Text(
            'Reset your password',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: civicNavy,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _sent
                ? 'If an account exists for this email, a password reset link has been sent.'
                : 'Enter your account email. We will send you a secure reset link.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF657181), height: 1.5),
          ),
          const SizedBox(height: 28),
          if (!_sent) ...[
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  hintText: 'Email address',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
                validator: _validateEmail,
              ),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Send reset link',
              loading: _loading,
              onPressed: _loading ? null : _sendResetEmail,
            ),
          ] else
            PrimaryButton(
              label: 'Back to login',
              onPressed: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
  }
}

class UpdatePasswordScreen extends StatefulWidget {
  const UpdatePasswordScreen({super.key});

  @override
  State<UpdatePasswordScreen> createState() => _UpdatePasswordScreenState();
}

class _UpdatePasswordScreenState extends State<UpdatePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _loading = false;

  @override
  void dispose() {
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _updatePassword() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.updatePassword(password: _password.text);
      final profile = await AuthService.syncProfile();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => HomeScreen(initialProfile: profile)),
        (route) => false,
      );
    } on AuthFlowException catch (error) {
      if (mounted) _showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 42),
          const Center(child: CivicLogo(size: 76)),
          const SizedBox(height: 24),
          const Text(
            'Choose a new password',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: civicNavy,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 26),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _password,
                  obscureText: _obscurePassword,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: InputDecoration(
                    hintText: 'New password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(_obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                    ),
                  ),
                  validator: (value) => value == null || value.length < 8
                      ? 'Use at least 8 characters'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirmPassword,
                  obscureText: _obscureConfirmPassword,
                  decoration: InputDecoration(
                    hintText: 'Confirm new password',
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                      icon: Icon(_obscureConfirmPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                    ),
                  ),
                  validator: (value) => value != _password.text
                      ? 'Passwords do not match'
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          PrimaryButton(
            label: 'Update password',
            loading: _loading,
            onPressed: _loading ? null : _updatePassword,
          ),
        ],
      ),
    );
  }
}

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.child,
    this.showBack = false,
  });

  final Widget child;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (showBack)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: civicTeal,
          foregroundColor: Colors.white,
          disabledBackgroundColor: civicTeal.withOpacity(.55),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 21,
                height: 21,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label),
                  if (icon != null) ...[
                    const SizedBox(width: 8),
                    Icon(icon, size: 19),
                  ],
                ],
              ),
      ),
    );
  }
}

String? _validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty ||
      !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
    return 'Enter a valid email address';
  }
  return null;
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}
