import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/auth_provider.dart';
import '../services/odoo_api.dart';
import '../services/cache_service.dart';
import '../services/connectivity_service.dart';
import '../utils/app_theme.dart';
import '../widgets/custom_widgets.dart';
import 'webview_screen.dart';

/// Main dashboard screen with native widgets and stats
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  final CacheService _cacheService = CacheService();
  
  Map<String, dynamic>? _dashboardStats;
  List<Map<String, dynamic>>? _recentOrders;
  List<Map<String, dynamic>>? _activities;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final apiService = context.read<OdooApiService>();
      
      // Try to load from cache first
      final cachedStats = await _cacheService.get<Map<String, dynamic>>(
        key: CacheKeys.dashboardStats,
      );
      
      if (cachedStats != null) {
        setState(() {
          _dashboardStats = cachedStats;
          _isLoading = false;
        });
      }

      // Fetch fresh data
      final results = await Future.wait([
        apiService.getDashboardStats(),
        apiService.getRecentOrders(limit: 5),
        apiService.getActivities(limit: 10),
      ]);

      setState(() {
        _dashboardStats = results[0] as Map<String, dynamic>;
        _recentOrders = results[1] as List<Map<String, dynamic>>;
        _activities = results[2] as List<Map<String, dynamic>>;
        _isLoading = false;
      });

      // Cache the stats
      await _cacheService.put(
        key: CacheKeys.dashboardStats,
        data: _dashboardStats,
        expiration: const Duration(minutes: 15),
      );
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomNav(),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
              onPressed: _loadDashboardData,
              child: const Icon(Icons.refresh),
            )
          : null,
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;
    
    return AppBar(
      title: Text(_getAppBarTitle()),
      actions: [
        // Connectivity indicator
        Consumer<ConnectivityService>(
          builder: (context, connectivity, _) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Icon(
                connectivity.isOnline ? Icons.wifi : Icons.wifi_off,
                color: connectivity.isOnline ? Colors.white : Colors.red[200],
                size: 20,
              ),
            );
          },
        ),
        
        // User avatar & menu
        PopupMenuButton<String>(
          offset: const Offset(0, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: Colors.white.withOpacity(0.2),
              child: Text(
                user?.name.isNotEmpty == true 
                    ? user!.name[0].toUpperCase() 
                    : '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          itemBuilder: (context) => [
            PopupMenuItem(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?.name ?? 'User',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    user?.email ?? '',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 'profile',
              child: Row(
                children: [
                  Icon(Icons.person_outline, size: 20),
                  SizedBox(width: 12),
                  Text('Profile'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'settings',
              child: Row(
                children: [
                  Icon(Icons.settings_outlined, size: 20),
                  SizedBox(width: 12),
                  Text('Settings'),
                ],
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 'logout',
              child: Row(
                children: [
                  Icon(Icons.logout, size: 20, color: AppTheme.errorColor),
                  SizedBox(width: 12),
                  Text('Logout', style: TextStyle(color: AppTheme.errorColor)),
                ],
              ),
            ),
          ],
          onSelected: (value) async {
            switch (value) {
              case 'logout':
                await authProvider.logout();
                if (mounted) {
                  Navigator.of(context).pushReplacementNamed('/login');
                }
                break;
              case 'profile':
              case 'settings':
                // Navigate to respective screens
                break;
            }
          },
        ),
      ],
    );
  }

  String _getAppBarTitle() {
    switch (_currentIndex) {
      case 0:
        return 'Dashboard';
      case 1:
        return 'Orders';
      case 2:
        return 'Odoo Web';
      case 3:
        return 'More';
      default:
        return 'Odoo Mobile';
    }
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return _buildDashboard();
      case 1:
        return _buildOrdersList();
      case 2:
        return const WebViewScreen();
      case 3:
        return _buildMoreSection();
      default:
        return _buildDashboard();
    }
  }

  Widget _buildDashboard() {
    if (_isLoading && _dashboardStats == null) {
      return const LoadingWidget();
    }

    if (_error != null && _dashboardStats == null) {
      return ErrorWidget(
        message: _error!,
        onRetry: _loadDashboardData,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Card
            _buildWelcomeCard(),
            
            const SizedBox(height: 24),
            
            // Stats Grid
            _buildStatsGrid(),
            
            const SizedBox(height: 24),
            
            // Chart Section
            _buildChartSection(),
            
            const SizedBox(height: 24),
            
            // Recent Orders
            _buildRecentOrdersSection(),
            
            const SizedBox(height: 24),
            
            // Quick Actions
            _buildQuickActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeCard() {
    final user = context.watch<AuthProvider>().user;
    final hour = DateTime.now().hour;
    String greeting = 'Good evening';
    if (hour < 12) greeting = 'Good morning';
    else if (hour < 17) greeting = 'Good afternoon';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor,
            AppTheme.primaryLight,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$greeting,',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.name ?? 'User',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Here\'s your business overview',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.trending_up_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    final sales = _dashboardStats?['sales'] ?? {};
    final purchases = _dashboardStats?['purchases'] ?? {};
    final invoices = _dashboardStats?['invoices'] ?? {};
    final products = _dashboardStats?['products'] ?? {};

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.4,
      children: [
        StatCard(
          title: 'Sales Orders',
          value: '${sales['total'] ?? 0}',
          subtitle: '${sales['pending'] ?? 0} pending',
          icon: Icons.shopping_cart_outlined,
          color: AppTheme.successColor,
        ),
        StatCard(
          title: 'Purchase Orders',
          value: '${purchases['total'] ?? 0}',
          subtitle: '${purchases['pending'] ?? 0} pending',
          icon: Icons.receipt_long_outlined,
          color: AppTheme.infoColor,
        ),
        StatCard(
          title: 'Invoices',
          value: '${invoices['total'] ?? 0}',
          subtitle: '${invoices['unpaid'] ?? 0} unpaid',
          icon: Icons.description_outlined,
          color: AppTheme.warningColor,
        ),
        StatCard(
          title: 'Products',
          value: '${products['total'] ?? 0}',
          subtitle: 'In catalog',
          icon: Icons.inventory_2_outlined,
          color: AppTheme.primaryColor,
        ),
      ],
    );
  }

  Widget _buildChartSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sales Overview',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 100,
                  barTouchData: BarTouchData(enabled: true),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              days[value.toInt() % 7],
                              style: const TextStyle(fontSize: 12),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: List.generate(7, (index) {
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: (index + 1) * 10.0 + (index % 3) * 15,
                          color: AppTheme.primaryColor,
                          width: 20,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentOrdersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Orders',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _currentIndex = 1),
              child: const Text('View All'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_recentOrders == null || _recentOrders!.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text('No recent orders'),
              ),
            ),
          )
        else
          ...(_recentOrders!.take(3).map((order) {
            final partnerName = order['partner_id'] is List 
                ? order['partner_id'][1] 
                : 'Unknown';
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                  child: const Icon(
                    Icons.receipt_outlined,
                    color: AppTheme.primaryColor,
                  ),
                ),
                title: Text(order['name'] ?? 'Order'),
                subtitle: Text(partnerName.toString()),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '\$${order['amount_total']?.toStringAsFixed(2) ?? '0.00'}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _getStateColor(order['state']).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        order['state']?.toString().toUpperCase() ?? 'DRAFT',
                        style: TextStyle(
                          fontSize: 10,
                          color: _getStateColor(order['state']),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          })),
      ],
    );
  }

  Color _getStateColor(String? state) {
    switch (state) {
      case 'sale':
        return AppTheme.successColor;
      case 'draft':
        return AppTheme.warningColor;
      case 'cancel':
        return AppTheme.errorColor;
      default:
        return AppTheme.textSecondary;
    }
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                icon: Icons.add_shopping_cart,
                label: 'New Sale',
                onTap: () => setState(() => _currentIndex = 2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                icon: Icons.person_add,
                label: 'Add Customer',
                onTap: () => setState(() => _currentIndex = 2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                icon: Icons.inventory,
                label: 'Products',
                onTap: () => setState(() => _currentIndex = 2),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.primaryColor),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrdersList() {
    if (_recentOrders == null) {
      return const LoadingWidget();
    }

    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _recentOrders!.length,
        itemBuilder: (context, index) {
          final order = _recentOrders![index];
          final partnerName = order['partner_id'] is List 
              ? order['partner_id'][1] 
              : 'Unknown';
          
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                child: const Icon(
                  Icons.receipt_outlined,
                  color: AppTheme.primaryColor,
                ),
              ),
              title: Text(
                order['name'] ?? 'Order',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(partnerName.toString()),
                  const SizedBox(height: 4),
                  Text(
                    order['date_order']?.toString().substring(0, 10) ?? '',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '\$${order['amount_total']?.toStringAsFixed(2) ?? '0.00'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getStateColor(order['state']).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      order['state']?.toString().toUpperCase() ?? 'DRAFT',
                      style: TextStyle(
                        fontSize: 11,
                        color: _getStateColor(order['state']),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMoreSection() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildMenuTile(
          icon: Icons.notifications_outlined,
          title: 'Notifications',
          subtitle: '${_activities?.length ?? 0} activities',
          onTap: () {},
        ),
        _buildMenuTile(
          icon: Icons.people_outline,
          title: 'Customers',
          subtitle: 'Manage customers',
          onTap: () => setState(() => _currentIndex = 2),
        ),
        _buildMenuTile(
          icon: Icons.inventory_2_outlined,
          title: 'Products',
          subtitle: 'Manage products',
          onTap: () => setState(() => _currentIndex = 2),
        ),
        _buildMenuTile(
          icon: Icons.analytics_outlined,
          title: 'Reports',
          subtitle: 'View reports',
          onTap: () => setState(() => _currentIndex = 2),
        ),
        const Divider(height: 32),
        _buildMenuTile(
          icon: Icons.settings_outlined,
          title: 'Settings',
          subtitle: 'App settings',
          onTap: () {},
        ),
        _buildMenuTile(
          icon: Icons.help_outline,
          title: 'Help & Support',
          subtitle: 'Get help',
          onTap: () {},
        ),
        _buildMenuTile(
          icon: Icons.privacy_tip_outlined,
          title: 'Privacy Policy',
          subtitle: 'View privacy policy',
          onTap: () {},
        ),
        _buildMenuTile(
          icon: Icons.description_outlined,
          title: 'Terms of Service',
          subtitle: 'View terms',
          onTap: () {},
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            'Version 1.0.0',
            style: TextStyle(color: Colors.grey[500]),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppTheme.primaryColor),
        ),
        title: Text(title),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _currentIndex,
      onTap: (index) => setState(() => _currentIndex = index),
      type: BottomNavigationBarType.fixed,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          activeIcon: Icon(Icons.dashboard),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.receipt_long_outlined),
          activeIcon: Icon(Icons.receipt_long),
          label: 'Orders',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.language_outlined),
          activeIcon: Icon(Icons.language),
          label: 'Web',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.more_horiz_outlined),
          activeIcon: Icon(Icons.more_horiz),
          label: 'More',
        ),
      ],
    );
  }
}
