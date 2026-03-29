import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import '../theme/app_theme.dart';
import '../models/jeevika_models.dart';
import '../providers/jeevika_providers.dart';
import '../services/jeevika_firebase_service.dart';
import 'worker_profile_screen.dart';

class ApplicantsListScreen extends StatefulWidget {
  final Job job;

  const ApplicantsListScreen({super.key, required this.job});

  @override
  State<ApplicantsListScreen> createState() => _ApplicantsListScreenState();
}

class _ApplicantsListScreenState extends State<ApplicantsListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appProvider =
          Provider.of<ApplicationProvider>(context, listen: false);
      appProvider.loadJobApplications(widget.job.jobId);
    });
  }



  Future<void> _updateApplicationStatus(
    Application application,
    String newStatus,
  ) async {
    final appProvider = Provider.of<ApplicationProvider>(context, listen: false);
    final authProvider = Provider.of<JeevikaAuthProvider>(context, listen: false);

    final success = await appProvider.updateApplicationStatus(
      application.applicationId,
      newStatus,
      jobTitle: widget.job.title,
      employerName: authProvider.jeevikaUser?.name ?? 'Employer',
      workerId: application.workerId,
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus == 'accepted'
                ? 'Application accepted successfully'
                : 'Application rejected',
          ),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } else if (mounted && appProvider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appProvider.errorMessage!),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Applicants'),
      ),
      body: Consumer<ApplicationProvider>(
        builder: (context, appProvider, child) {
          if (appProvider.isLoading && appProvider.jobApplications.isEmpty) {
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
                    onPressed: () {
                      appProvider.loadJobApplications(widget.job.jobId);
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (appProvider.jobApplications.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 64,
                    color: AppTheme.grey400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No applicants yet',
                    style: AppTextStyles.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Applications will appear here',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppTheme.grey600,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              appProvider.loadJobApplications(widget.job.jobId);
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: appProvider.jobApplications.length,
              itemBuilder: (context, index) {
                final application = appProvider.jobApplications[index];
                return _buildApplicantCard(application);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildApplicantCard(Application application) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => WorkerProfileScreen(
                workerId: application.workerId,
                jobId: widget.job.jobId,
              ),
            ),
          );
        },
        child: FutureBuilder<JeevikaUser?>(
          future: JeevikaFirebaseService.getJeevikaUser(application.workerId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final worker = snapshot.data;
            return Padding(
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
                              application.workerName,
                              style: AppTextStyles.titleLarge.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (worker != null) ...[
                              const SizedBox(height: 4),
                              RatingBarIndicator(
                                rating: worker.rating,
                                itemBuilder: (context, index) => const Icon(
                                  Icons.star,
                                  color: AppTheme.secondaryColor,
                                ),
                                itemCount: 5,
                                itemSize: 20.0,
                                direction: Axis.horizontal,
                              ),
                            ],
                          ],
                        ),
                      ),
                      _buildStatusChip(application.status),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        'Applied ${_getTimeAgo(application.timestamp)}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppTheme.grey600,
                        ),
                      ),
                      const Spacer(),
                      if (application.status == 'pending') ...[
                        ElevatedButton(
                          onPressed: () =>
                              _updateApplicationStatus(application, 'rejected'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.errorColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                          ),
                          child: const Text('Reject'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () =>
                              _updateApplicationStatus(application, 'accepted'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.successColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                          ),
                          child: const Text('Accept'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status) {
      case 'accepted':
        color = AppTheme.successColor;
        break;
      case 'rejected':
        color = AppTheme.errorColor;
        break;
      default:
        color = AppTheme.warningColor;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.toUpperCase(),
        style: AppTextStyles.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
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

