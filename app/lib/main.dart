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
                height: 140,
                width: 140,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withOpacity(0.25),
                      Colors.white.withOpacity(0.12),
                    ],
                  ),
                  border: Border.all(color: Colors.white.withOpacity(0.3)),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.yesCyan.withOpacity(0.2),
                      blurRadius: 35,
                      offset: const Offset(0, 12),
                    ),
                    BoxShadow(
                      color: Colors.white.withOpacity(0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    color: Colors.white.withOpacity(0.15),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Image.asset(
                      'UEFA.png',
                      fit: BoxFit.contain,
                    ),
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
      
      // Defer refresh until after the current frame to avoid rebuilding during modal close
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _refresh();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Login Successful')),
          );
        }
      });
      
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
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    var codeSent = false;
    var isSendingCode = false;
    var isVerifying = false;
    String? statusMessage;
    var statusIsError = false;
    var isModalActive = true;

    UserProfile? profile;
    try {
      profile = await showModalBottomSheet<UserProfile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F0F1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: StatefulBuilder(
            builder: (modalContext, setModalState) {
              void safeSetState(void Function() fn) {
                if (isModalActive && sheetContext.mounted) {
                  setModalState(fn);
                }
              }

              Future<void> sendCode() async {
                final email = emailController.text.trim();
                if (!_isValidEmail(email)) {
                  safeSetState(() {
                    statusMessage = 'Enter a valid email address to receive the code.';
                    statusIsError = true;
                  });
                  return;
                }
                safeSetState(() {
                  isSendingCode = true;
                  statusMessage = null;
                });
                try {
                  await _authService.sendEmailCode(email);
                  safeSetState(() {
                    codeSent = true;
                    statusMessage = 'Code sent to $email. Check your inbox.';
                    statusIsError = false;
                  });
                } catch (error) {
                  safeSetState(() {
                    statusMessage = 'Failed to send code: $error';
                    statusIsError = true;
                  });
                } finally {
                  safeSetState(() {
                    isSendingCode = false;
                  });
                }
              }

              Future<void> verify() async {
                final email = emailController.text.trim();
                final code = codeController.text.trim();
                if (!_isValidEmail(email) || code.isEmpty) {
                  safeSetState(() {
                    statusMessage = 'Enter both email and the 6-digit code.';
                    statusIsError = true;
                  });
                  return;
                }
                safeSetState(() {
                  isVerifying = true;
                  statusMessage = null;
                });
                try {
                  final result = await _authService.loginWithEmailOtp(email: email, code: code);
                  isModalActive = false;
                  if (sheetContext.mounted) {
                    Navigator.of(sheetContext).pop(result);
                  }
                } on DatabaseBusyException catch (_) {
                  safeSetState(() {
                    statusMessage = 'Database Busy: Please try again in a moment.';
                    statusIsError = true;
                    isVerifying = false;
                  });
                } catch (error) {
                  safeSetState(() {
                    statusMessage = 'Verification failed. Double-check the code and try again.';
                    statusIsError = true;
                    isVerifying = false;
                  });
                }
              }

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Login with Email OTP',
                          style: Theme.of(modalContext)
                              .textTheme
                              .displayMedium
                              ?.copyWith(fontSize: 20),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          isModalActive = false;
                          Navigator.of(sheetContext).pop();
                        },
                        icon: const Icon(Icons.close, color: Colors.white70),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Step 1 · Send yourself a one-time code.',
                    style: Theme.of(modalContext)
                        .textTheme
                        .labelMedium
                        ?.copyWith(color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailController,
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
                      onPressed: isSendingCode ? null : sendCode,
                      child: isSendingCode
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(codeSent ? 'Resend Code' : 'Send Code'),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Step 2 · Enter the 6-digit code from your inbox.',
                    style: Theme.of(modalContext)
                        .textTheme
                        .labelMedium
                        ?.copyWith(color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: codeController,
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
                      onPressed: isVerifying ? null : verify,
                      child: isVerifying
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Verify & Continue'),
                    ),
                  ),
                  if (statusMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      statusMessage!,
                      style: Theme.of(modalContext).textTheme.labelMedium?.copyWith(
                            color: statusIsError ? Colors.redAccent : Colors.greenAccent,
                          ),
                    ),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
    } finally {
      emailController.dispose();
      codeController.dispose();
    }

    // Handle login result in the page context, fully outside the modal
    if (profile != null && mounted) {
      context.read<UserProvider>().setUser(profile);
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Login Successful')),
      );
    }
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

