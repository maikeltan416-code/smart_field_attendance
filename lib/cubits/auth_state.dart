sealed class AuthState {
  const AuthState();
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthLoading extends AuthState {
  const AuthLoading();
}

final class AuthBiometricRequired extends AuthState {
  final String username;
  final String? message;
  final bool isVerifying;

  const AuthBiometricRequired({
    required this.username,
    this.message,
    this.isVerifying = false,
  });
}

final class AuthAuthenticated extends AuthState {
  final String username;
  final String maskedToken;

  const AuthAuthenticated({
    required this.username,
    required this.maskedToken,
  });
}

final class AuthUnauthenticated extends AuthState {
  final String? message;

  const AuthUnauthenticated({this.message});
}
