import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/interceptors/logging_interceptor.dart';
import '../../../shared/widgets/network_logs_sheet.dart';
import '../../auth/auth_provider.dart';
import '../file_manager_provider.dart';
import 'download_tab.dart';
import 'files_tab.dart';
import 'upload_tab.dart';

class MainDashboardScreen extends StatefulWidget {
  const MainDashboardScreen({super.key});

  @override
  State<MainDashboardScreen> createState() => _MainDashboardScreenState();
}

class _MainDashboardScreenState extends State<MainDashboardScreen> {
  FileManagerProvider? _fileProvider;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<FileManagerProvider>();
      _fileProvider = provider;
      provider.addListener(_handleNotification);
      if (!provider.hasLoadedOnce) {
        provider.loadFiles();
      }
    });
  }

  @override
  void dispose() {
    _fileProvider?.removeListener(_handleNotification);
    super.dispose();
  }

  void _handleNotification() {
    if (!mounted) return;
    final provider = _fileProvider;
    if (provider == null) return;
    final message = provider.pendingNotification;
    if (message == null) return;
    final isError = provider.pendingNotificationIsError;
    provider.clearNotification();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError
              ? Theme.of(context).colorScheme.error
              : ApiConstants.tealDeep,
          content: Text(message),
        ),
      );
  }

  void _openLogsSheet(BuildContext context, NetworkLogStore logStore) {
    final fileProvider = context.read<FileManagerProvider>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.78,
        child: NetworkLogsSheet(
          logStore: logStore,
          onTestJwtRefresh: () {
            fileProvider.testJwtRefreshFlow();
          },
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final fileProvider = context.read<FileManagerProvider>();
    final authProvider = context.read<AuthProvider>();
    fileProvider.resetForLogout();
    await authProvider.logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final fileManager = context.watch<FileManagerProvider>();
    final logStore = fileManager.dioClient.logStore;
    final userEmail = auth.tokens?.userEmail ?? '';

    return DefaultTabController(
      length: 3,
      initialIndex: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: ApiConstants.tealSeed,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'OceanDrive',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 19,
                ),
              ),
              if (userEmail.isNotEmpty)
                Text(
                  userEmail,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFE0F2F1),
                  ),
                ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Тест оновлення JWT',
              onPressed: fileManager.testJwtRefreshFlow,
              icon: const Icon(Icons.key_rounded),
            ),
            AnimatedBuilder(
              animation: logStore,
              builder: (context, _) {
                final count = logStore.entries.length;
                return IconButton(
                  tooltip: 'Журнал Dio та Interceptors',
                  onPressed: () => _openLogsSheet(context, logStore),
                  icon: Badge(
                    isLabelVisible: count > 0,
                    label: Text('$count'),
                    child: const Icon(Icons.terminal_rounded),
                  ),
                );
              },
            ),
            IconButton(
              tooltip: 'Оновити список файлів',
              onPressed: () => fileManager.loadFiles(forceRefresh: true),
              icon: const Icon(Icons.refresh_rounded),
            ),
            IconButton(
              tooltip: 'Вийти з акаунта',
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
          bottom: TabBar(
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: const Color(0xFFB2DFDB),
            tabs: [
              Tab(
                icon: Badge(
                  isLabelVisible: fileManager.activeUploadsCount > 0,
                  label: Text('${fileManager.activeUploadsCount}'),
                  child: const Icon(Icons.cloud_upload_outlined),
                ),
                text: 'Завантаження',
              ),
              Tab(
                icon: Badge(
                  isLabelVisible: fileManager.activeDownloadsCount > 0,
                  label: Text('${fileManager.activeDownloadsCount}'),
                  child: const Icon(Icons.cloud_download_outlined),
                ),
                text: 'Встановлення',
              ),
              const Tab(
                icon: Icon(Icons.folder_outlined),
                text: 'Файли',
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            UploadTab(),
            DownloadTab(),
            FilesTab(),
          ],
        ),
      ),
    );
  }
}