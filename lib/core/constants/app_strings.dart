// lib/core/constants/app_strings.dart

/// Centralised string constants — avoids magic strings scattered across the
/// codebase and makes future i18n trivially easy.
abstract final class AppStrings {
  // ── App ────────────────────────────────────────────────────────────────────
  static const String appName = 'TravelMate';
  static const String tagline = 'Your journey starts here';

  // ── Auth – General ─────────────────────────────────────────────────────────
  static const String email = 'Email';
  static const String password = 'Password';
  static const String confirmPassword = 'Confirm Password';
  static const String fullName = 'Full Name';
  static const String orContinueWith = 'Or continue with';

  // ── Login ──────────────────────────────────────────────────────────────────
  static const String welcomeBack = 'Welcome back! 👋';
  static const String loginSubtitle = 'Sign in to continue your adventure';
  static const String login = 'Log In';
  static const String forgotPassword = 'Forgot Password?';
  static const String noAccount = "Don't have an account? ";
  static const String signUp = 'Sign Up';
  static const String loginSuccess = 'Logged in successfully!';

  // ── Sign Up ────────────────────────────────────────────────────────────────
  static const String createAccount = 'Create Account 🌍';
  static const String signUpSubtitle = 'Join millions of happy travellers';
  static const String alreadyHaveAccount = 'Already have an account? ';
  static const String signIn = 'Sign In';
  static const String signUpSuccess = 'Account created successfully!';

  // ── Validation ─────────────────────────────────────────────────────────────
  static const String fieldRequired = 'This field is required';
  static const String invalidEmail = 'Please enter a valid email address';
  static const String passwordTooShort =
      'Password must be at least 8 characters';
  static const String passwordNoUppercase =
      'Password must contain an uppercase letter';
  static const String passwordNoNumber = 'Password must contain a number';
  static const String passwordsDoNotMatch = 'Passwords do not match';
  static const String nameTooShort = 'Name must be at least 2 characters';

  // ── Navigation ─────────────────────────────────────────────────────────────
  static const String home = 'Home';
  static const String explore = 'Explore';
  static const String bookings = 'Bookings';
  static const String profile = 'Profile';

  // ── Home ───────────────────────────────────────────────────────────────────
  static const String goodMorning = 'Good Morning';
  static const String goodAfternoon = 'Good Afternoon';
  static const String goodEvening = 'Good Evening';
  static const String whereToNext = 'Where to next? ✈️';
  static const String searchHint = 'Search destinations...';
  static const String popularDestinations = 'Popular Destinations';
  static const String recommendedPackages = 'Recommended Packages';
  static const String seeAll = 'See All';
  static const String perPerson = '/ person';
  static const String rating = 'Rating';
  static const String days = 'days';
  static const String bookNow = 'Book Now';

  // ── Misc ───────────────────────────────────────────────────────────────────
  static const String retry = 'Retry';
  static const String ok = 'OK';
  static const String cancel = 'Cancel';
  static const String loading = 'Loading...';
  static const String somethingWentWrong =
      'Something went wrong. Please try again.';
}
