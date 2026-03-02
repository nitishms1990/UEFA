import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:privy_flutter/privy_flutter.dart';

import 'data/mock_market_feed.dart';
import 'models/user_profile.dart';
import 'pages/bet_history_page.dart';
import 'providers/user_provider.dart';
import 'services/auth_service.dart';
import 'services/market_service.dart';
import 'services/web3_service.dart';
import 'theme/app_theme.dart';
import 'widgets/glow_button.dart';
import 'widgets/market_card.dart';
import 'widgets/trade_panel.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final privyConfig = PrivyConfig(
    appId: 'cmm1ruwv200470djlk9c467kr',
    appClientId: 'client-WY6Whir8zZUuumxHuN1BG2WTpryJx534mLdzD9anZsoDF',
    logLevel: PrivyLogLevel.verbose,
  );
  final privy = Privy.init(config: privyConfig);
  print('🔧 Privy initialized - Chain ID 80002 (Polygon Amoy) will be set in transactions');
  runApp(PredictionMarketApp(privy: privy));
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry, this.error});

  final VoidCallback onRetry;
  final Object? error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.white70, size: 48),
            const SizedBox(height: 16),
            Text(
              'Unable to load live markets',
              style: Theme.of(context)
                  .textTheme
                  .displayMedium
                  ?.copyWith(fontSize: 20),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              error?.toString() ?? 'Please check the backend server and retry.',
              style: Theme.of(context).textTheme.labelMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            GlowButton(
              label: 'Retry',
              style: AppTheme.yesButtonStyle,
              glowColor: AppTheme.yesCyan,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginScreen extends StatelessWidget {
  const _LoginScreen({required this.onEmailLogin});

  final VoidCallback onEmailLogin;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                height: 160,
                width: 160,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withOpacity(0.28),
                      Colors.white.withOpacity(0.10),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.45),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.yesCyan.withOpacity(0.35),
                      blurRadius: 40,
                      spreadRadius: 2,
                      offset: const Offset(0, 12),
                    ),
                    BoxShadow(
                      color: Colors.white.withOpacity(0.08),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Image.asset(
                    'UEFA.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'UEFA Predictions Hub',
                style: textTheme.displayLarge?.copyWith(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'Predict Champions League outcomes.\nTrack your bets on-chain.',
                style: textTheme.labelMedium?.copyWith(
                  color: Colors.white70,
                  fontSize: 15,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  color: Colors.white.withOpacity(0.08),
                  border: Border.all(color: Colors.white.withOpacity(0.12)),
                ),
                child: _LoginCard(
                  onEmailLogin: onEmailLogin,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard({required this.onEmailLogin});

  final VoidCallback onEmailLogin;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Get Started',
          style: Theme.of(context).textTheme.displayMedium?.copyWith(
                fontSize: 20,
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 10),
        Text(
          'Secure email login. Your wallet is created automatically.',
          style: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(
                color: Colors.white60,
                fontSize: 14,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: GlowButton(
            label: 'Login with Email',
            style: AppTheme.yesButtonStyle,
            glowColor: AppTheme.yesCyan,
            onPressed: onEmailLogin,
          ),
        ),
      ],
    );
  }
}

class _EmailOtpSheet extends StatefulWidget {
  const _EmailOtpSheet({
    required this.authService,
    required this.onLogin,
  });

  final AuthService authService;
  final Future<bool> Function(Future<UserProfile> Function()) onLogin;

  @override
  State<_EmailOtpSheet> createState() => _EmailOtpSheetState();
}

class _EmailOtpSheetState extends State<_EmailOtpSheet> {
  late final TextEditingController _emailController;
  late final TextEditingController _codeController;

  bool _codeSent = false;
  bool _isSendingCode = false;
  bool _isVerifying = false;
  String? _statusMessage;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _codeController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String value) {
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    return emailRegex.hasMatch(value);
  }

  Future<void> _sendCode() async {
    final email = _emailController.text.trim();
    if (!_isValidEmail(email)) {
      setState(() {
        _statusMessage = 'Enter a valid email address to receive the code.';
        _statusIsError = true;
      });
      return;
    }
    setState(() {
      _isSendingCode = true;
      _statusMessage = null;
    });
    try {
      await widget.authService.sendEmailCode(email);
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _statusMessage = 'Code sent to $email. Check your inbox.';
        _statusIsError = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Failed to send code: $error';
        _statusIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSendingCode = false;
        });
      }
    }
  }

  Future<void> _verify() async {
    final email = _emailController.text.trim();
    final code = _codeController.text.trim();
    if (!_isValidEmail(email) || code.isEmpty) {
      setState(() {
        _statusMessage = 'Enter both email and the 6-digit code.';
        _statusIsError = true;
      });
      return;
    }
    setState(() {
      _isVerifying = true;
      _statusMessage = null;
    });
    final success = await widget.onLogin(
      () => widget.authService.loginWithEmailOtp(email: email, code: code),
    );
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _statusMessage = 'Verification failed. Double-check the code and try again.';
        _statusIsError = true;
        _isVerifying = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Login with Email OTP',
                  style: Theme.of(context)
                      .textTheme
                      .displayMedium
                      ?.copyWith(fontSize: 20),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Step 1 · Send yourself a one-time code.',
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email address',
              filled: true,
              fillColor: Color(0xFF1C1C2B),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSendingCode ? null : _sendCode,
              child: _isSendingCode
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_codeSent ? 'Resend Code' : 'Send Code'),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Step 2 · Enter the 6-digit code from your inbox.',
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _codeController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Verification code',
              filled: true,
              fillColor: Color(0xFF1C1C2B),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isVerifying ? null : _verify,
              child: _isVerifying
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Verify & Continue'),
            ),
          ),
          if (_statusMessage != null) ...[
            const SizedBox(height: 16),
            Text(
              _statusMessage!,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: _statusIsError ? Colors.redAccent : Colors.greenAccent,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.user});

  final UserProfile user;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Colors.white.withOpacity(0.08),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.white.withOpacity(0.15),
                child: const Icon(Icons.person, color: Colors.white70),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome, ${user.displayName}',
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.shortWallet,
                      style: Theme.of(context)
                          .textTheme
                          .labelMedium
                          ?.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF1EDB8F).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFF1EDB8F)),
                ),
                child: const Text(
                  'Linked',
                  style: TextStyle(
                    color: Color(0xFF1EDB8F),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const BetHistoryPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.history, size: 18),
                  label: const Text('My Bets'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.vividCyan,
                    side: BorderSide(color: AppTheme.vividCyan.withOpacity(0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: const Color(0xFF0F0F1A),
                      title: const Text(
                        'Logout',
                        style: TextStyle(color: Colors.white),
                      ),
                      content: const Text(
                        'Are you sure you want to logout?',
                        style: TextStyle(color: Colors.white70),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text(
                            'Logout',
                            style: TextStyle(color: Colors.redAccent),
                          ),
                        ),
                      ],
                    ),
                  );

                  if (confirmed == true && context.mounted) {
                    final authService = context.read<AuthService>();
                    final userProvider = context.read<UserProvider>();
                    
                    try {
                      await authService.logout();
                      userProvider.clear();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Successfully logged out'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Logout failed: $e'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    }
                  }
                },
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Logout'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: BorderSide(color: Colors.redAccent.withOpacity(0.5)),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inbox_outlined, color: Colors.white70, size: 48),
            const SizedBox(height: 16),
            Text(
              'No Champions League markets are available right now.',
              style: Theme.of(context)
                  .textTheme
                  .displayMedium
                  ?.copyWith(fontSize: 20),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Try refreshing in a moment to pull the latest fixtures.',
              style: Theme.of(context).textTheme.labelMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            GlowButton(
              label: 'Refresh',
              style: AppTheme.yesButtonStyle,
              glowColor: AppTheme.yesCyan,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

class PredictionMarketApp extends StatelessWidget {
  const PredictionMarketApp({super.key, required this.privy});

  final Privy privy;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
        Provider<Privy>.value(value: privy),
        Provider<AuthService>(
          create: (_) => AuthService(privy: privy),
        ),
        Provider<Web3Service>(
          create: (_) => Web3Service(privy: privy),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Prediction Market',
        theme: AppTheme.themeData,
        home: const MarketHomePage(),
      ),
    );
  }
}

class MarketHomePage extends StatefulWidget {
  const MarketHomePage({super.key});

  @override
  State<MarketHomePage> createState() => _MarketHomePageState();
}

class _MarketHomePageState extends State<MarketHomePage> {
  final MarketService _service = MarketService();
  late final AuthService _authService;
  late Future<List<MarketFeedItem>> _marketsFuture;

  @override
  void initState() {
    super.initState();
    final privy = context.read<Privy>();
    _authService = AuthService(privy: privy);
    _marketsFuture = _loadFeed();
  }

  Future<List<MarketFeedItem>> _loadFeed() async {
    final markets = await _service.fetchMarkets();
    return markets.map(MarketFeedItem.fromMarket).toList(growable: false);
  }

  void _refresh() {
    setState(() {
      _marketsFuture = _loadFeed();
    });
  }

  String _fixtureKey(String marketId) {
    final parts = marketId.split('_');
    return parts.isEmpty ? marketId : parts.first;
  }

  Future<bool> _handleLogin(Future<UserProfile> Function() action) async {
    try {
      final profile = await action();
      if (!mounted) return false;
      context.read<UserProvider>().setUser(profile);
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Login Successful')),
      );
      return true;
    } on DatabaseBusyException catch (_) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Database Busy: Please try logging in again in a moment.'),
        ),
      );
      return false;
    } catch (error) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Login failed: $error')),
      );
      return false;
    }
  }

  Future<void> _showEmailOtpSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F0F1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _EmailOtpSheet(
        authService: _authService,
        onLogin: (loginFn) => _handleLogin(loginFn),
      ),
    );
  }

  bool _isValidEmail(String value) {
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    return emailRegex.hasMatch(value);
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    return Container(
      decoration: const BoxDecoration(
        gradient: AppTheme.scaffoldGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: userProvider.isLoggedIn
              ? FutureBuilder<List<MarketFeedItem>>(
                  future: _marketsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return _ErrorState(onRetry: _refresh, error: snapshot.error);
                    }

                    final feed = snapshot.data ?? [];
                    if (feed.isEmpty) {
                      return _EmptyState(onRetry: _refresh);
                    }

                    final heroMarket = feed.first;
                    final seenFixtures = <String>{
                      _fixtureKey(heroMarket.market.marketId)
                    };
                    final trendingMarkets = <MarketFeedItem>[];

                    for (final item in feed.skip(1)) {
                      final key = _fixtureKey(item.market.marketId);
                      if (seenFixtures.contains(key)) {
                        continue;
                      }
                      seenFixtures.add(key);
                      trendingMarkets.add(item);
                      if (trendingMarkets.length == 5) {
                        break;
                      }
                    }

                    if (trendingMarkets.isEmpty && feed.length > 1) {
                      trendingMarkets.add(feed[1]);
                    }
                    final textTheme = Theme.of(context).textTheme;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 32,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'UCL Knockout Match Feed',
                            style: textTheme.displayLarge,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Live Polymarket-grade predictions for upcoming Champions League ties.',
                            style: textTheme.labelMedium,
                          ),
                          const SizedBox(height: 20),
                          if (userProvider.user != null)
                            _ProfileCard(user: userProvider.user!),
                          const SizedBox(height: 28),
                          _MatchOfTheWeek(hero: heroMarket),
                          const SizedBox(height: 32),
                          _SectionHeader(
                            title: 'Trending Predictions',
                            onViewAll: () {},
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 220,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemBuilder: (context, index) {
                                final item = trendingMarkets[index];
                                return _TrendingCard(item: item);
                              },
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 20),
                              itemCount: trendingMarkets.length,
                            ),
                          ),
                          const SizedBox(height: 32),
                          _SectionHeader(
                            title: 'All Markets',
                            onViewAll: () {},
                          ),
                          const SizedBox(height: 16),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemBuilder: (context, index) {
                              final item = feed[index];
                              return MarketCard(
                                market: item.market,
                                homeTeam: item.home,
                                awayTeam: item.away,
                                matchDate: item.dateLabel,
                                firstLegScore: item.firstLegScore,
                              );
                            },
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 20),
                            itemCount: feed.length,
                          ),
                          const SizedBox(height: 32),
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              color: Colors.white.withOpacity(0.06),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.12),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Quick Actions',
                                  style: textTheme.displayMedium?.copyWith(
                                    fontSize: 18,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: GlowButton(
                                        label: 'Refresh Feed',
                                        style: AppTheme.yesButtonStyle,
                                        glowColor: AppTheme.yesCyan,
                                        onPressed: _refresh,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: GlowButton(
                                        label: 'Create Market',
                                        style: AppTheme.noButtonStyle,
                                        glowColor: AppTheme.noMagenta,
                                        onPressed: () {},
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Refresh pulls the latest fixtures. Create Market is a placeholder for future admin tooling.',
                                  style: textTheme.labelMedium?.copyWith(
                                    color: Colors.white60,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                )
              : _LoginScreen(
                  onEmailLogin: _showEmailOtpSheet,
                ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onViewAll});

  final String title;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.displayMedium?.copyWith(
                fontSize: 20,
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
        ),
        const Spacer(),
        TextButton(
          onPressed: onViewAll,
          child: const Text('View All'),
        ),
      ],
    );
  }
}

class _MatchOfTheWeek extends StatelessWidget {
  const _MatchOfTheWeek({required this.hero});

  final MarketFeedItem hero;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 260,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: Image.network(
                hero.heroImageUrl,
                fit: BoxFit.cover,
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withOpacity(0.65),
                    Colors.black.withOpacity(0.15)
                  ],
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: const Text(
                      'Match of the Week',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${hero.home.name} vs ${hero.away.name}',
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          fontSize: 34,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hero.market.question,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: Colors.white70,
                          fontSize: 16,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: GlowButton(
                      label: 'Predict ${hero.market.outcomeA}',
                      style: AppTheme.yesButtonStyle,
                      glowColor: AppTheme.yesCyan,
                      onPressed: () => showTradePanel(
                        context,
                        hero.market,
                        hero.market.outcomeA,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendingCard extends StatelessWidget {
  const _TrendingCard({required this.item});

  final MarketFeedItem item;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                color: Colors.white.withOpacity(0.08),
                border: Border.all(color: Colors.white.withOpacity(0.15)),
                image: DecorationImage(
                  image: NetworkImage(item.heroImageUrl),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    Colors.black.withOpacity(0.45),
                    BlendMode.darken,
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.dateLabel,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const Spacer(),
                  Text(
                    '${item.home.name} vs ${item.away.name}',
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                          fontSize: 22,
                          color: Colors.white,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.market.question,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: Colors.white70,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

