import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/auth_provider.dart';
import '../utils/app_theme.dart';

/// WebView screen for displaying Odoo web interface
/// Injects session cookies for seamless authentication
class WebViewScreen extends StatefulWidget {
  final String? initialPath;
  
  const WebViewScreen({
    super.key,
    this.initialPath,
  });

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  double _loadingProgress = 0;
  String _currentUrl = '';
  bool _canGoBack = false;
  bool _canGoForward = false;

  @override
  void initState() {
    super.initState();
    _initializeWebView();
  }

  void _initializeWebView() {
    final authProvider = context.read<AuthProvider>();
    final session = authProvider.session;
    
    if (session == null) {
      return;
    }

    final baseUrl = session.serverUrl;
    final initialUrl = widget.initialPath != null 
        ? '$baseUrl${widget.initialPath}'
        : '$baseUrl/web';

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            setState(() {
              _isLoading = true;
              _currentUrl = url;
            });
          },
          onProgress: (progress) {
            setState(() {
              _loadingProgress = progress / 100;
            });
          },
          onPageFinished: (url) async {
            setState(() {
              _isLoading = false;
            });
            await _updateNavigationState();
          },
          onNavigationRequest: (request) {
            // Allow all navigation within the Odoo domain
            if (request.url.startsWith(baseUrl)) {
              return NavigationDecision.navigate;
            }
            
            // Handle external links
            if (request.url.startsWith('http')) {
              // Could open in external browser
              return NavigationDecision.prevent;
            }
            
            return NavigationDecision.navigate;
          },
          onWebResourceError: (error) {
            _showError('Failed to load page: ${error.description}');
          },
        ),
      )
      ..setUserAgent(
        'Mozilla/5.0 (Linux; Android 10; Mobile) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/91.0.4472.120 Mobile Safari/537.36'
      );

    // Set cookies for authentication
    _setCookies(baseUrl, session.cookies);
    
    // Load the initial URL
    _controller.loadRequest(Uri.parse(initialUrl));
  }

  Future<void> _setCookies(String baseUrl, Map<String, String>? cookies) async {
    if (cookies == null) return;

    final cookieManager = WebViewCookieManager();
    
    // Clear existing cookies
    await cookieManager.clearCookies();
    
    // Set session cookies
    for (final entry in cookies.entries) {
      await cookieManager.setCookie(
        WebViewCookie(
          name: entry.key,
          value: entry.value,
          domain: Uri.parse(baseUrl).host,
          path: '/',
        ),
      );
    }
  }

  Future<void> _updateNavigationState() async {
    final canGoBack = await _controller.canGoBack();
    final canGoForward = await _controller.canGoForward();
    
    setState(() {
      _canGoBack = canGoBack;
      _canGoForward = canGoForward;
    });
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    
    if (authProvider.session == null) {
      return const Center(
        child: Text('Please log in to access Odoo Web'),
      );
    }

    return Column(
      children: [
        // Loading progress bar
        if (_isLoading)
          LinearProgressIndicator(
            value: _loadingProgress,
            backgroundColor: Colors.grey[200],
            valueColor: const AlwaysStoppedAnimation<Color>(
              AppTheme.primaryColor,
            ),
          ),
        
        // WebView
        Expanded(
          child: Stack(
            children: [
              WebViewWidget(controller: _controller),
              
              // Loading overlay
              if (_isLoading && _loadingProgress < 0.3)
                Container(
                  color: Colors.white,
                  child: const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                          color: AppTheme.primaryColor,
                        ),
                        SizedBox(height: 16),
                        Text('Loading Odoo...'),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        
        // Navigation bar
        _buildNavigationBar(),
      ],
    );
  }

  Widget _buildNavigationBar() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Back button
          IconButton(
            icon: Icon(
              Icons.arrow_back_ios_rounded,
              color: _canGoBack 
                  ? AppTheme.primaryColor 
                  : Colors.grey[400],
            ),
            onPressed: _canGoBack 
                ? () => _controller.goBack()
                : null,
          ),
          
          // Forward button
          IconButton(
            icon: Icon(
              Icons.arrow_forward_ios_rounded,
              color: _canGoForward 
                  ? AppTheme.primaryColor 
                  : Colors.grey[400],
            ),
            onPressed: _canGoForward 
                ? () => _controller.goForward()
                : null,
          ),
          
          // Refresh button
          IconButton(
            icon: Icon(
              _isLoading ? Icons.close : Icons.refresh,
              color: AppTheme.primaryColor,
            ),
            onPressed: () {
              if (_isLoading) {
                _controller.reload();
              } else {
                _controller.reload();
              }
            },
          ),
          
          // Home button
          IconButton(
            icon: const Icon(
              Icons.home_outlined,
              color: AppTheme.primaryColor,
            ),
            onPressed: () {
              final session = context.read<AuthProvider>().session;
              if (session != null) {
                _controller.loadRequest(
                  Uri.parse('${session.serverUrl}/web'),
                );
              }
            },
          ),
          
          // Open in browser
          IconButton(
            icon: const Icon(
              Icons.open_in_new,
              color: AppTheme.primaryColor,
            ),
            onPressed: () {
              // Could open current URL in external browser
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Current URL: $_currentUrl')),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Quick access WebView for specific Odoo paths
class OdooQuickWebView extends StatelessWidget {
  final String title;
  final String path;

  const OdooQuickWebView({
    super.key,
    required this.title,
    required this.path,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: WebViewScreen(initialPath: path),
    );
  }
}
