
import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../services/recently_played_service.dart';
import '../services/theme_service.dart';

class SettingsPage extends StatefulWidget {
  final VoidCallback onRecentlyPlayedCleared;

  const SettingsPage({
    super.key,
    required this.onRecentlyPlayedCleared,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final RecentlyPlayedService _recentService =
      RecentlyPlayedService();

  final AuthService _authService = AuthService();

  bool _isLoggingOut = false;

  Future<void> _confirmClearRecentlyPlayed() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Recently Played?'),
        content: const Text(
          'This will clear your recently played history. '
          'Your songs and playlists will not be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await _recentService.clearRecentlyPlayed();

    if (!mounted) return;

    widget.onRecentlyPlayedCleared();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Recently Played history cleared'),
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('About Music Player'),
        content: const Text(
          'A music player that lets you listen to songs '
          'stored on your device.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout() async {
    debugPrint('Logout button tapped');

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text(
          'Are you sure you want to log out of your account?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      debugPrint('Starting Firebase sign out...');

      await _authService.signOut();

      debugPrint('Firebase sign out successful');
      debugPrint(
        'Current user: ${_authService.currentUser}',
      );
    } catch (e, stackTrace) {
      debugPrint('Logout error: $e');
      debugPrint('Stack trace: $stackTrace');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logout failed: $e'),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 12,
        top: 24,
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeService.isDark.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('Appearance'),

            Card(
              child: SwitchListTile(
                secondary: Icon(
                  isDark
                      ? Icons.dark_mode_outlined
                      : Icons.light_mode_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: const Text(
                  'Dark Theme',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  isDark
                      ? 'Dark mode enabled'
                      : 'Light mode enabled',
                ),
                value: isDark,
                activeThumbColor:
                    Theme.of(context).colorScheme.primary,
                onChanged: (value) async {
                  await ThemeService.toggleTheme(value);

                  if (mounted) {
                    setState(() {});
                  }
                },
              ),
            ),

            _buildSectionTitle('Library'),

            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.history,
                  color: Colors.orange,
                ),
                title: const Text(
                  'Clear Recently Played',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'Remove your recently played history',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _confirmClearRecentlyPlayed,
              ),
            ),

            _buildSectionTitle('About'),

            Card(
              child: ListTile(
                leading: Icon(
                  Icons.music_note,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: const Text(
                  'Music Player',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'About this application',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _showAboutDialog,
              ),
            ),

            _buildSectionTitle('Account'),

            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.logout,
                  color: Colors.red,
                ),
                title: const Text(
                  'Logout',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.red,
                  ),
                ),
                subtitle: const Text(
                  'Sign out of your account',
                ),
                trailing: _isLoggingOut
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.chevron_right),
                onTap: _isLoggingOut
                    ? null
                    : _confirmLogout,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
