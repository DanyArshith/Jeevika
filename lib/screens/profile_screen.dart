import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/jeevika_providers.dart';
import '../services/jeevika_firebase_service.dart';
import '../models/jeevika_models.dart';
import '../widgets/custom_button.dart';
import 'auth_screen.dart';
import 'notifications_screen.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, int> _stats = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfileData();
    });
  }

  void _loadProfileData() {
    final authProvider = Provider.of<JeevikaAuthProvider>(context, listen: false);
    final feedbackProvider = Provider.of<FeedbackProvider>(context, listen: false);
    final notificationProvider = Provider.of<NotificationProvider>(context, listen: false);

    if (authProvider.user != null && authProvider.jeevikaUser != null) {
      final userId = authProvider.user!.uid;
      final role = authProvider.jeevikaUser!.role;

      // Load stats
      if (role == 'worker') {
        JeevikaFirebaseService.getWorkerStats(userId).then((stats) {
          if (mounted) {
            setState(() => _stats = stats);
          }
        });
        notificationProvider.loadUserNotifications(userId);
      } else if (role == 'employer') {
        JeevikaFirebaseService.getEmployerStats(userId).then((stats) {
          if (mounted) {
            setState(() => _stats = stats);
          }
        });
      }

      // Load feedbacks
      feedbackProvider.loadUserFeedbacks(userId);
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final authProvider =
          Provider.of<JeevikaAuthProvider>(context, listen: false);
      await authProvider.signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const AuthScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const EditProfileScreen(),
                ),
              );
            },
            icon: const Icon(Icons.edit),
          ),
        ],
      ),
      body: Consumer2<JeevikaAuthProvider, FeedbackProvider>(
        builder: (context, authProvider, feedbackProvider, child) {
          if (authProvider.jeevikaUser == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = authProvider.jeevikaUser!;
          final isWorker = user.role == 'worker';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Header
                _buildProfileHeader(user),
                const SizedBox(height: 32),

                // Statistics
                Text('Statistics', style: AppTextStyles.subheading),
                const SizedBox(height: 16),
                _buildStatsCards(isWorker),
                const SizedBox(height: 32),

                // Rating
                Row(
                  children: [
                    Text('Rating', style: AppTextStyles.subheading),
                    const Spacer(),
                    RatingBarIndicator(
                      rating: user.rating,
                      itemBuilder: (context, index) => const Icon(
                        Icons.star,
                        color: AppTheme.secondaryColor,
                      ),
                      itemCount: 5,
                      itemSize: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      user.rating.toStringAsFixed(1),
                      style: AppTextStyles.titleLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // Employer-specific content
                if (!isWorker) ...[
                  _buildEmployerJobsSection(authProvider),
                  const SizedBox(height: 32),
                ],

                // Worker-specific content
                if (isWorker) ...[
                  _buildWorkerJobsSection(authProvider),
                  const SizedBox(height: 32),
                ],

                // Feedbacks
                Text('Feedbacks', style: AppTextStyles.subheading),
                const SizedBox(height: 16),
                if (feedbackProvider.userFeedbacks.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          Icon(
                            Icons.comment_outlined,
                            size: 48,
                            color: AppTheme.grey400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No feedbacks yet',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppTheme.grey600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...feedbackProvider.userFeedbacks.take(5).map((feedback) {
                    return _buildFeedbackCard(feedback);
                  }),
                const SizedBox(height: 24),

                // Notifications Button (for workers)
                if (isWorker)
                  Consumer<NotificationProvider>(
                    builder: (context, notificationProvider, child) {
                      final unreadCount = notificationProvider.unreadCount;
                      
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => const NotificationsScreen(),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.notifications_outlined,
                                  color: AppTheme.primaryColor,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Notifications',
                                    style: AppTextStyles.titleMedium,
                                  ),
                                ),
                                if (unreadCount > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.errorColor,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '$unreadCount',
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.chevron_right,
                                  color: AppTheme.grey400,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                // Sign Out Button
                CustomButton(
                  text: 'Sign Out',
                  onPressed: _signOut,
                  isOutlined: true,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileHeader(JeevikaUser user) {
    return Row(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
              style: AppTextStyles.headline.copyWith(
                color: AppTheme.primaryColor,
              ),
            ),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.name,
                style: AppTextStyles.headline,
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: user.role == 'worker'
                      ? AppTheme.primaryColor.withOpacity(0.1)
                      : AppTheme.secondaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  user.role.toUpperCase(),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: user.role == 'worker'
                        ? AppTheme.primaryColor
                        : AppTheme.onSecondaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsCards(bool isWorker) {
    if (_stats.isEmpty) {
      return const SizedBox(
        height: 100,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (isWorker) {
      return Row(
        children: [
          Expanded(
            child: _buildStatCard(
              'Applications',
              _stats['totalApplications']?.toString() ?? '0',
              Icons.work_outline,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildStatCard(
              'Completed',
              _stats['completedJobs']?.toString() ?? '0',
              Icons.check_circle_outline,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildStatCard(
              'Active',
              _stats['activeJobs']?.toString() ?? '0',
              Icons.pending_outlined,
            ),
          ),
        ],
      );
    } else {
      return Row(
        children: [
          Expanded(
            child: _buildStatCard(
              'Jobs Posted',
              _stats['totalJobs']?.toString() ?? '0',
              Icons.business_center_outlined,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildStatCard(
              'Workers Hired',
              _stats['workersHired']?.toString() ?? '0',
              Icons.people_outline,
            ),
          ),
        ],
      );
    }
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.grey200),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyles.headline.copyWith(
              fontSize: 24,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppTheme.grey600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackCard(JobFeedback feedback) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                RatingBarIndicator(
                  rating: feedback.rating,
                  itemBuilder: (context, index) => const Icon(
                    Icons.star,
                    color: AppTheme.secondaryColor,
                  ),
                  itemCount: 5,
                  itemSize: 16,
                ),
                const Spacer(),
                Text(
                  _getTimeAgo(feedback.createdAt),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppTheme.grey600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (feedback.comment.isNotEmpty)
              Text(
                feedback.comment,
                style: AppTextStyles.bodyMedium,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmployerJobsSection(JeevikaAuthProvider authProvider) {
    return StreamBuilder<List<Job>>(
      stream: authProvider.user != null
          ? JeevikaFirebaseService.employerJobsStream(authProvider.user!.uid)
          : Stream.value([]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final allJobs = snapshot.data!;
        final completedJobs = allJobs.where((j) => j.status == 'completed').toList();
        final activeJobs = allJobs.where((j) => j.status != 'completed').toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('My Jobs', style: AppTextStyles.subheading),
            const SizedBox(height: 16),
            if (activeJobs.isEmpty && completedJobs.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'No jobs posted yet',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppTheme.grey600,
                    ),
                  ),
                ),
              )
            else ...[
              if (activeJobs.isNotEmpty) ...[
                Text(
                  'Active Jobs (${activeJobs.length})',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                ...activeJobs.take(5).map((job) => _buildJobCard(job, authProvider)),
                const SizedBox(height: 24),
              ],
              if (completedJobs.isNotEmpty) ...[
                Text(
                  'Completed Jobs (${completedJobs.length})',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                ...completedJobs.take(5).map((job) => _buildJobCard(job, authProvider)),
              ],
            ],
          ],
        );
      },
    );
  }

  Widget _buildJobCard(Job job, JeevikaAuthProvider authProvider) {
    return StreamBuilder<List<Application>>(
      stream: JeevikaFirebaseService.jobApplicationsStream(job.jobId),
      builder: (context, snapshot) {
        final applications = snapshot.data ?? [];
        final acceptedWorkers = applications
            .where((app) => app.status == 'accepted' || app.status == 'completed')
            .toList();

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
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
                            style: AppTextStyles.titleMedium.copyWith(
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
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: job.status == 'completed'
                            ? AppTheme.successColor.withOpacity(0.1)
                            : AppTheme.primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        job.status.toUpperCase(),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: job.status == 'completed'
                              ? AppTheme.successColor
                              : AppTheme.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (acceptedWorkers.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Workers:',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppTheme.grey600,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...acceptedWorkers.map((application) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Icon(Icons.person_outline, size: 16, color: AppTheme.grey600),
                          const SizedBox(width: 8),
                          Text(
                            application.workerName,
                            style: AppTextStyles.bodyMedium,
                          ),
                          const Spacer(),
                          Text(
                            application.status == 'completed' ? 'Completed' : 'Active',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: application.status == 'completed'
                                  ? AppTheme.successColor
                                  : AppTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWorkerJobsSection(JeevikaAuthProvider authProvider) {
    return StreamBuilder<List<Application>>(
      stream: authProvider.user != null
          ? JeevikaFirebaseService.workerApplicationsStream(authProvider.user!.uid)
          : Stream.value([]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final allApplications = snapshot.data!;
        final acceptedApplications = allApplications
            .where((app) => app.status == 'accepted' || app.status == 'completed')
            .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Accepted Jobs', style: AppTextStyles.subheading),
            const SizedBox(height: 16),
            if (acceptedApplications.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'No accepted jobs yet',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppTheme.grey600,
                    ),
                  ),
                ),
              )
            else
              ...acceptedApplications.take(5).map((application) {
                return FutureBuilder<Job?>(
                  future: JeevikaFirebaseService.getJobById(application.jobId),
                  builder: (context, jobSnapshot) {
                    if (!jobSnapshot.hasData || jobSnapshot.data == null) {
                      return const SizedBox.shrink();
                    }

                    final job = jobSnapshot.data!;
                    return FutureBuilder<JeevikaUser?>(
                      future: JeevikaFirebaseService.getJeevikaUser(application.employerId),
                      builder: (context, employerSnapshot) {
                        final employerName = employerSnapshot.data?.name ?? 'Employer';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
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
                                            style: AppTextStyles.titleMedium.copyWith(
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
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: application.status == 'completed'
                                            ? AppTheme.successColor.withOpacity(0.1)
                                            : AppTheme.primaryColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        application.status.toUpperCase(),
                                        style: AppTextStyles.labelSmall.copyWith(
                                          color: application.status == 'completed'
                                              ? AppTheme.successColor
                                              : AppTheme.primaryColor,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Icon(Icons.business_outlined,
                                        size: 16, color: AppTheme.grey600),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Employer: $employerName',
                                      style: AppTextStyles.bodyMedium,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              }),
          ],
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