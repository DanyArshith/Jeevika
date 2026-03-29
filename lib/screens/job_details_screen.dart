import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../models/jeevika_models.dart';
import '../providers/jeevika_providers.dart';
import '../widgets/custom_button.dart';
import 'post_job_screen.dart';
import 'applicants_list_screen.dart';

class JobDetailsScreen extends StatelessWidget {
  final Job job;

  const JobDetailsScreen({super.key, required this.job});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<JeevikaAuthProvider>(context);
    final isWorker = authProvider.jeevikaUser?.role == 'worker';
    final isEmployer = authProvider.jeevikaUser?.role == 'employer';
    final isOwner = isEmployer && authProvider.user?.uid == job.employerId;

    return Scaffold(
      appBar: AppBar(title: const Text('Job Details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category Icon
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  JobCategory.categoryIcons[job.category] ?? '💼',
                  style: const TextStyle(fontSize: 32),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Title
            Text(job.title, style: AppTextStyles.headline),
            const SizedBox(height: 8),

            // Category
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                job.category,
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Description
            Text('Description', style: AppTextStyles.subheading),
            const SizedBox(height: 8),
            Text(job.description, style: AppTextStyles.bodyMedium),
            const SizedBox(height: 24),

            // Details
            _buildDetailRow(
              icon: Icons.currency_rupee,
              label: 'Wage per Day',
              value: '₹${job.wagePerDay.toInt()}',
            ),
            _buildDetailRow(
              icon: Icons.people_outline,
              label: 'Workers Needed',
              value: '${job.workersNeeded}',
            ),
            if (job.duration != null)
              _buildDetailRow(
                icon: Icons.schedule_outlined,
                label: 'Duration',
                value: job.duration!,
              ),
            _buildDetailRow(
              icon: Icons.location_on_outlined,
              label: 'Status',
              value: job.status.toUpperCase(),
            ),
            const SizedBox(height: 24),

            // Apply Button (for workers)
            if (isWorker && job.status == 'open')
              Consumer2<ApplicationProvider, JeevikaAuthProvider>(
                builder: (context, appProvider, authProvider2, child) {
                  return FutureBuilder<bool>(
                    future: appProvider.hasWorkerApplied(
                      authProvider.user!.uid,
                      job.jobId,
                    ),
                    builder: (context, snapshot) {
                      final hasApplied = snapshot.data ?? false;
                      return CustomButton(
                        text: hasApplied ? 'Applied' : 'Apply Now',
                        onPressed: hasApplied
                            ? null
                            : () async {
                                final worker = authProvider2.jeevikaUser;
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

                                final success = await appProvider
                                    .createApplication(application);

                                if (success && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Application submitted successfully',
                                      ),
                                      backgroundColor: AppTheme.successColor,
                                    ),
                                  );
                                  Navigator.of(context).pop();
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
                        isLoading: appProvider.isLoading,
                      );
                    },
                  );
                },
              ),

            // View Applicants Button (for employer)
            if (isOwner)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => ApplicantsListScreen(job: job),
                      ),
                    );
                  },
                  icon: const Icon(Icons.people_outline),
                  label: const Text('View Applicants'),
                ),
              ),

            // Edit/Delete Buttons (for employer)
            if (isOwner)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CustomButton(
                    text: 'Edit Job',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => PostJobScreen(existingJob: job),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Delete Job'),
                          content: const Text(
                            'Are you sure you want to delete this job?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );

                      if (confirmed == true && context.mounted) {
                        final jobProvider = Provider.of<JobProvider>(
                          context,
                          listen: false,
                        );
                        await jobProvider.deleteJob(job.jobId);
                        if (context.mounted) {
                          Navigator.of(context).pop();
                        }
                      }
                    },
                    child: const Text('Delete Job'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppTheme.grey600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(value, style: AppTextStyles.titleMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
