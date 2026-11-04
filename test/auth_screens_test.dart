import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lawcompanionchatbot/screens/login_screen.dart';
import 'package:lawcompanionchatbot/screens/signup_screen.dart';

void main() {
  group('LoginScreen Widget Tests', () {
    testWidgets('renders all initial login fields and UI elements', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      expect(find.text('Welcome'), findsOneWidget);
      expect(find.text('Login to your Law Companion account'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
      expect(find.text('Sign in with Google'), findsOneWidget);
      expect(find.text('Sign Up'), findsOneWidget);
    });

    testWidgets('validates empty email on Login', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      // Tap Login button directly
      final loginBtn = find.widgetWithText(ElevatedButton, 'Login');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pump();

      expect(find.text('Please enter your email'), findsOneWidget);
    });

    testWidgets('validates invalid email format on Login', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), 'invalid-email');

      final loginBtn = find.widgetWithText(ElevatedButton, 'Login');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pump();

      expect(find.text('Please enter a valid email address'), findsOneWidget);
    });

    testWidgets('validates empty password on Login', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), 'valid@example.com');

      final loginBtn = find.widgetWithText(ElevatedButton, 'Login');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pump();

      expect(find.text('Please enter your password'), findsOneWidget);
    });

    testWidgets('validates password length under 6 characters on Login', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), 'valid@example.com');
      await tester.enterText(textFields.at(1), '123');

      final loginBtn = find.widgetWithText(ElevatedButton, 'Login');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pump();

      expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    });

    testWidgets('toggles password visibility on Login', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      // Password field starts obscured
      TextField passwordField = tester.widget(find.byType(TextField).at(1));
      expect(passwordField.obscureText, isTrue);

      // Tap toggle icon
      final toggleIcon = find.byIcon(Icons.visibility_off_outlined);
      expect(toggleIcon, findsOneWidget);
      await tester.tap(toggleIcon);
      await tester.pump();

      passwordField = tester.widget(find.byType(TextField).at(1));
      expect(passwordField.obscureText, isFalse);
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    });
  });

  group('SignupScreen Widget Tests', () {
    testWidgets('renders all initial sign up fields and UI elements', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SignupScreen(),
        ),
      );

      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Create your Law Companion account'), findsOneWidget);
      expect(find.text('Name'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Confirm Password'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Sign Up'), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
    });

    testWidgets('validates empty name on SignUp', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SignupScreen(),
        ),
      );

      final signUpBtn = find.widgetWithText(ElevatedButton, 'Sign Up');
      await tester.ensureVisible(signUpBtn);
      await tester.tap(signUpBtn);
      await tester.pump();

      expect(find.text('Please enter your name'), findsOneWidget);
    });

    testWidgets('validates invalid name characters on SignUp', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SignupScreen(),
        ),
      );

      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), '12345');

      final signUpBtn = find.widgetWithText(ElevatedButton, 'Sign Up');
      await tester.ensureVisible(signUpBtn);
      await tester.tap(signUpBtn);
      await tester.pump();

      expect(find.text('Please enter a valid name (letters only)'), findsOneWidget);
    });

    testWidgets('validates password requirement on SignUp', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SignupScreen(),
        ),
      );

      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), 'John Doe');
      await tester.enterText(textFields.at(1), 'john@example.com');
      await tester.enterText(textFields.at(2), 'short');

      final signUpBtn = find.widgetWithText(ElevatedButton, 'Sign Up');
      await tester.ensureVisible(signUpBtn);
      await tester.tap(signUpBtn);
      await tester.pump();

      expect(find.text('Password must be at least 8 characters long'), findsOneWidget);

      // Now enter password without special characters
      await tester.enterText(textFields.at(2), 'password123');
      await tester.tap(signUpBtn);
      await tester.pump();

      expect(
        find.text('Password must contain at least 1 special character (!@#\$&*~_)'),
        findsOneWidget,
      );
    });

    testWidgets('validates password matching on SignUp', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SignupScreen(),
        ),
      );

      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), 'John Doe');
      await tester.enterText(textFields.at(1), 'john@example.com');
      await tester.enterText(textFields.at(2), 'Pass@word123');
      await tester.enterText(textFields.at(3), 'Pass@word456');

      final signUpBtn = find.widgetWithText(ElevatedButton, 'Sign Up');
      await tester.ensureVisible(signUpBtn);
      await tester.tap(signUpBtn);
      await tester.pump();

      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('toggles password and confirm password visibility on SignUp', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SignupScreen(),
        ),
      );

      // Both start obscured
      TextField passwordField = tester.widget(find.byType(TextField).at(2));
      TextField confirmField = tester.widget(find.byType(TextField).at(3));
      expect(passwordField.obscureText, isTrue);
      expect(confirmField.obscureText, isTrue);

      // Find toggle icons
      final toggleIcons = find.byIcon(Icons.visibility_off_outlined);
      expect(toggleIcons, findsNWidgets(2));

      // Toggle first
      await tester.tap(toggleIcons.at(0));
      await tester.pump();

      passwordField = tester.widget(find.byType(TextField).at(2));
      expect(passwordField.obscureText, isFalse);

      // Toggle second
      final secondToggle = find.byIcon(Icons.visibility_off_outlined);
      await tester.ensureVisible(secondToggle);
      await tester.tap(secondToggle);
      await tester.pump();

      confirmField = tester.widget(find.byType(TextField).at(3));
      expect(confirmField.obscureText, isFalse);
    });
  });
}
