import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../models/jeevika_models.dart';
import '../providers/jeevika_providers.dart';
import '../services/jeevika_firebase_service.dart';
import 'job_details_screen.dart';

class ApplicationsScreen extends StatefulWidget {
  const ApplicationsScreen({super.key});

  @override
  State<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends State<ApplicationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadApplications();
    });
  }

  void _loadApplications() {
    final authProvider = Provider.of<JeevikaAuthProvider>(
      context,
      listen: false,
    );
    final appProvider = Provider.of<ApplicationProvider>(
      context,
      listen: false,
    );

    if (authProvider.user != null) {
      appProvider.loadWorkerApplications(authProvider.user!.uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Applications')),
      body: Consumer<ApplicationProvider>(
        builder: (context, appProvider, child) {
          if (appProvider.isLoading && appProvider.workerApplications.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (appProvider.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    appProvider.errorMessage!,
                    style: AppTextStyles.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadApplications,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (appProvider.workerApplications.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.assignment_outlined,
                    size: 64,
                    color: AppTheme.grey400,
                  ),
                  const SizedBox(height: 16),
                  Text('No applications yet', style: AppTextStyles.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'Your job applications will appear here',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppTheme.grey600,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _loadApplications(),
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: appProvider.workerApplications.length,
              itemBuilder: (context, index) {
                final application = appProvider.workerApplications[index];
                return _buildApplicationCard(application);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildApplicationCard(Application application) {
    return FutureBuilder<Job?>(
      future: JeevikaFirebaseService.getJobById(application.jobId),
      builder: (context, jobSnapshot) {
        if (!jobSnapshot.hasData) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final job = jobSnapshot.data!;

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => JobDetailsScreen(job: job),
                ),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              job.title,
                              style: AppTextStyles.titleLarge.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              job.category,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _buildStatusChip(application.status),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Icons.currency_rupee,
                        size: 16,
                        color: AppTheme.grey600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${job.wagePerDay.toInt()}/day',
                        style: AppTextStyles.bodyMedium,
                      ),
                      const SizedBox(width: 16),
                      Icon(
                        Icons.access_time_outlined,
                        size: 16,
                        color: AppTheme.grey600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Applied ${_getTimeAgo(application.timestamp)}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppTheme.grey600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    IconData icon;
    switch (status) {
      case 'accepted':
        color = AppTheme.successColor;
        icon = Icons.check_circle;
        break;
      case 'rejected':
        color = AppTheme.errorColor;
        icon = Icons.cancel;
        break;
      default:
        color = AppTheme.warningColor;
        icon = Icons.pending;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            status.toUpperCase(),
            style: AppTextStyles.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}
