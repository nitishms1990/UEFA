class UserProfile {
  const UserProfile({
    required this.privyDid,
    required this.walletAddress,
    required this.displayName,
    required this.walletType,
    required this.createdAt,
  });

  final String privyDid;
  final String walletAddress;
  final String displayName;
  final String walletType;
  final String createdAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      privyDid: json['privy_did'] as String,
      walletAddress: json['wallet_address'] as String,
      displayName: json['display_name'] as String,
      walletType: json['wallet_type'] as String,
      createdAt: json['created_at'] as String,
    );
  }

  String get shortWallet {
    if (walletAddress.length <= 10) {
      return walletAddress;
    }
    return '${walletAddress.substring(0, 6)}...${walletAddress.substring(walletAddress.length - 4)}';
  }
}
