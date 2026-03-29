import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../models/jeevika_models.dart';
import '../providers/jeevika_providers.dart';
import '../screens/applicants_list_screen.dart';
import '../screens/applications_screen.dart';

class JobCard extends StatelessWidget {
  final Job job;
  final VoidCallback onTap;
  final double? distance;
  final bool showApplicantsButton; // Hide on discover page for employers

  const JobCard({
    super.key,
    required this.job,
    required this.onTap,
    this.distance,
    this.showApplicantsButton = true, // Default to true
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        JobCategory.categoryIcons[job.category] ?? '💼',
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.title,
                          style: AppTextStyles.titleLarge.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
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
                  if (distance != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.grey100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: AppTheme.grey600,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${distance!.toStringAsFixed(1)} km',
                            style: AppTextStyles.bodySmall,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                job.description,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppTheme.grey700,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.currency_rupee,
                          size: 16,
                          color: AppTheme.onSecondaryColor,
                        ),
                        Text(
                          '${job.wagePerDay.toInt()}/day',
                          style: AppTextStyles.labelMedium.copyWith(
                            color: AppTheme.onSecondaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (job.workersNeeded > 1)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.grey100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 16,
                            color: AppTheme.grey700,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${job.workersNeeded} workers',
                            style: AppTextStyles.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  const Spacer(),
                  Text(
                    _getTimeAgo(job.createdAt),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppTheme.grey500,
                    ),
                  ),
                ],
              ),
              // Action Buttons
              Consumer<JeevikaAuthProvider>(
                builder: (context, authProvider, child) {
                  final isWorker = authProvider.jeevikaUser?.role == 'worker';
                  final isOwner = authProvider.user?.uid == job.employerId;

                  if (!isWorker && !isOwner) return const SizedBox.shrink();

                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      children: [
                        if (isWorker && job.status == 'open') ...[
                          Expanded(
                            child: _buildApplyButton(context, authProvider),
                          ),
                        ],
                        if (isOwner && showApplicantsButton) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        ApplicantsListScreen(job: job),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.people_outline, size: 18),
                              label: const Text('View Applicants'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildApplyButton(
    BuildContext context,
    JeevikaAuthProvider authProvider,
  ) {
    return Consumer<ApplicationProvider>(
      builder: (context, appProvider, child) {
        return FutureBuilder<bool>(
          future: appProvider.hasWorkerApplied(
            authProvider.user!.uid,
            job.jobId,
          ),
          builder: (context, snapshot) {
            final hasApplied = snapshot.data ?? false;
            
            if (hasApplied) {
              return OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ApplicationsScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: const Text('Applied'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.successColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              );
            }

            return ElevatedButton.icon(
              onPressed: () async {
                final worker = authProvider.jeevikaUser;
                if (worker == null) return;

                final application = Application(
                  applicationId: '',
                  jobId: job.jobId,
                  workerId: authProvider.user!.uid,
                  employerId: job.employerId,
                  status: 'pending',
                  timestamp: DateTime.now(),
                  workerName: worker.name,
                  workerPhone: worker.phoneNumber ?? '',
                );

                final success = await appProvider.createApplication(application);

                if (success && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Application submitted successfully'),
                      backgroundColor: AppTheme.successColor,
                    ),
                  );
                } else if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        appProvider.errorMessage ??
                            'Failed to submit application',
                      ),
                      backgroundColor: AppTheme.errorColor,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.send, size: 18),
              label: const Text('Apply'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            );
          },
        );
      },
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
