import 'package:otp/otp.dart';

class TotpService {
  /// Generates a random base32 encoded TOTP secret
  String generateSecret() {
    return OTP.randomSecret();
  }

  /// Validates a TOTP code against a given secret
  bool validateCode(String secret, String code) {
    if (code.length != 6) return false;
    
    // Generate the current TOTP token
    final currentCode = OTP.generateTOTPCodeString(
      secret,
      DateTime.now().millisecondsSinceEpoch,
      algorithm: Algorithm.SHA1,
      isGoogle: true, // Standard Bitwarden/Google mode
    );
    
    // Allow for a little clock drift (±30 seconds)
    final previousCode = OTP.generateTOTPCodeString(
      secret,
      DateTime.now().millisecondsSinceEpoch - 30000,
      algorithm: Algorithm.SHA1,
      isGoogle: true,
    );
    
    final nextCode = OTP.generateTOTPCodeString(
      secret,
      DateTime.now().millisecondsSinceEpoch + 30000,
      algorithm: Algorithm.SHA1,
      isGoogle: true,
    );

    return code == currentCode || code == previousCode || code == nextCode;
  }

  /// Generates the otpauth URI expected by Bitwarden/Google Authenticator
  String getProvisioningUri(String accountName, String secret, {String issuer = "Holf Vault"}) {
    final encodedIssuer = Uri.encodeComponent(issuer);
    final encodedAccount = Uri.encodeComponent(accountName);
    return 'otpauth://totp/$encodedIssuer:$encodedAccount?secret=$secret&issuer=$encodedIssuer&algorithm=SHA1&digits=6&period=30';
  }
}
