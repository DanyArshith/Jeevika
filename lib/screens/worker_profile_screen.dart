import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../models/jeevika_models.dart';
import '../providers/jeevika_providers.dart';
import '../services/jeevika_firebase_service.dart';
import '../widgets/custom_button.dart';

class WorkerProfileScreen extends StatefulWidget {
  final String workerId;
  final String? jobId; // Optional: for context when accessed from applicants list

  const WorkerProfileScreen({
    super.key,
    required this.workerId,
    this.jobId,
  });

  @override
  State<WorkerProfileScreen> createState() => _WorkerProfileScreenState();
}

class _WorkerProfileScreenState extends State<WorkerProfileScreen> {
  final _commentController = TextEditingController();
  final _nameController = TextEditingController();
  final _skillsController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isSubmittingFeedback = false;
  bool _isEditing = false;
  double _selectedRating = 5.0;
  List<String> _skills = [];
  JeevikaUser? _worker;
  Stream<JeevikaUser?>? _userStream;

  @override
  void dispose() {
    _commentController.dispose();
    _nameController.dispose();
    _skillsController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadWorkerData() async {
    final worker = await JeevikaFirebaseService.getJeevikaUser(widget.workerId);
    if (worker != null && mounted) {
      setState(() {
        _worker = worker;
        _nameController.text = worker.name;
        _skills = List.from(worker.skills);
        _skillsController.text = _skills.join(', ');
        _phoneController.text = worker.phoneNumber ?? '';
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadWorkerData();
    });
    _userStream = JeevikaFirebaseService.jeevikaUserStream(widget.workerId);
  }

  Future<void> _callWorker(String phoneNumber) async {
    final uri = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to make phone call'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _openWhatsApp(String phoneNumber) async {
    // Remove any non-digit characters except +
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri.parse('https://wa.me/$cleanPhone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open WhatsApp'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Name cannot be empty'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    final authProvider = Provider.of<JeevikaAuthProvider>(context, listen: false);
    if (authProvider.user == null || _worker == null) return;

    try {
      // Update skills
      final skillsList = _skillsController.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      final updatedUser = _worker!.copyWith(
        name: _nameController.text.trim(),
        skills: skillsList,
        phoneNumber: _phoneController.text.trim(),
      );
      await JeevikaFirebaseService.updateJeevikaUser(updatedUser);

      await _loadWorkerData();

      if (mounted) {
        setState(() => _isEditing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update profile: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _submitFeedback() async {
    if (_commentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a comment'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    final authProvider = Provider.of<JeevikaAuthProvider>(context, listen: false);
    if (authProvider.user == null) return;

    setState(() => _isSubmittingFeedback = true);

    try {
      final feedback = WorkerFeedback(
        feedbackId: '',
        workerId: widget.workerId,
        employerId: authProvider.user!.uid,
        rating: _selectedRating,
        comment: _commentController.text.trim(),
        timestamp: DateTime.now(),
        jobId: widget.jobId,
      );

      await JeevikaFirebaseService.createWorkerFeedback(feedback);

      if (mounted) {
        _commentController.clear();
        _selectedRating = 5.0;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Feedback submitted successfully'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit feedback: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmittingFeedback = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Worker Profile'),
        actions: [
          Consumer<JeevikaAuthProvider>(
            builder: (context, authProvider, child) {
              final isOwnProfile = authProvider.user?.uid == widget.workerId;
              final isEmployer = authProvider.jeevikaUser?.role == 'employer';
              if (isOwnProfile || isEmployer) {
                return IconButton(
                  icon: Icon(_isEditing ? Icons.close : Icons.edit),
                  onPressed: () {
                    setState(() {
                      _isEditing = !_isEditing;
                      if (!_isEditing) {
                        _loadWorkerData(); // Reset changes
                      }
                    });
                  },
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: StreamBuilder<JeevikaUser?>(
        stream: _userStream,
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (userSnapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: AppTheme.errorColor),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading profile: ${userSnapshot.error}',
                    style: AppTextStyles.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      _loadWorkerData();
                      setState(() {
                        _userStream = JeevikaFirebaseService.jeevikaUserStream(widget.workerId);
                      });
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (!userSnapshot.hasData || userSnapshot.data == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.person_off_outlined, size: 64, color: AppTheme.grey400),
                  const SizedBox(height: 16),
                  Text(
                    'Worker profile not found',
                    style: AppTextStyles.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'The worker profile does not exist',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppTheme.grey600,
                    ),
                  ),
                ],
              ),
            );
          }

          final worker = userSnapshot.data!;
          if (worker.role != 'worker') {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.info_outline, size: 64, color: AppTheme.warningColor),
                  const SizedBox(height: 16),
                  Text(
                    'User is not a worker',
                    style: AppTextStyles.titleLarge,
                  ),
                ],
              ),
            );
          }

          return Consumer<JeevikaAuthProvider>(
            builder: (context, authProvider, child) {
              final isOwnProfile = authProvider.user?.uid == widget.workerId;
              final isEmployer = authProvider.jeevikaUser?.role == 'employer';

              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Worker Header
                    _buildWorkerHeader(worker, isOwnProfile),
                    const SizedBox(height: 24),

                

                    // Worker Details Section
                    if (_isEditing && isOwnProfile)
                      _buildEditSection()
                    else
                      _buildDetailsSection(worker, isEmployer),

                    const SizedBox(height: 32),

                    // Rating Section
                    _buildRatingSection(worker),
                    const SizedBox(height: 32),

                    // Feedbacks Section
                    _buildFeedbacksSection(),

                    // Submit Feedback Section (only for employers)
                    if (!isOwnProfile && isEmployer)
                      _buildFeedbackForm(),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildWorkerHeader(JeevikaUser worker, bool isOwnProfile) {
    return Row(
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              worker.name.isNotEmpty ? worker.name[0].toUpperCase() : 'W',
              style: AppTextStyles.headline.copyWith(
                color: AppTheme.primaryColor,
                fontSize: 40,
              ),
            ),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isEditing && isOwnProfile)
                TextField(
                  controller: _nameController,
                  style: AppTextStyles.headline,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                )
              else
                Text(
                  worker.name,
                  style: AppTextStyles.headline,
                ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'WORKER',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (worker.phoneNumber != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.phone_outlined, size: 16, color: AppTheme.grey600),
                    const SizedBox(width: 4),
                    Text(
                      worker.phoneNumber!,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppTheme.grey600,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }



  Widget _buildDetailsSection(JeevikaUser worker, bool isEmployer) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Details', style: AppTextStyles.subheading),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildDetailRow(
                  icon: Icons.person_outline,
                  label: 'Name',
                  value: worker.name,
                ),
                if (worker.phoneNumber != null) ...[
                  const Divider(),
                  _buildDetailRow(
                    icon: Icons.phone_outlined,
                    label: 'Phone',
                    value: worker.phoneNumber!,
                  ),
                ],
                if (worker.skills.isNotEmpty) ...[
                  const Divider(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.work_outline, color: AppTheme.grey600, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Skills',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppTheme.grey600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: worker.skills.map((skill) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    skill,
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppTheme.primaryColor,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
                if (worker.location != null) ...[
                  const Divider(),
                  _buildDetailRow(
                    icon: Icons.location_on_outlined,
                    label: 'Location',
                    value: '${worker.location!.latitude.toStringAsFixed(4)}, ${worker.location!.longitude.toStringAsFixed(4)}',
                  ),
                ],
                const Divider(),
                _buildDetailRow(
                  icon: Icons.language_outlined,
                  label: 'Language',
                  value: worker.language.toUpperCase(),
                ),
                if (worker.phoneNumber != null && isEmployer) ...[
                  const Divider(),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _callWorker(worker.phoneNumber!),
                          icon: const Icon(Icons.call),
                          label: const Text('Call'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.successColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _openWhatsApp(worker.phoneNumber!),
                          icon: const Icon(Icons.wechat),
                          label: const Text('WhatsApp'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF25D366),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Edit Profile', style: AppTextStyles.subheading),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _skillsController,
                  decoration: const InputDecoration(
                    labelText: 'Skills (comma separated)',
                    hintText: 'e.g., Farming, Construction, Cooking',
                    prefixIcon: Icon(Icons.work_outline),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 24),
                CustomButton(
                  text: 'Save Changes',
                  onPressed: _saveProfile,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppTheme.grey600, size: 20),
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
              const SizedBox(height: 4),
              Text(
                value,
                style: AppTextStyles.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRatingSection(JeevikaUser worker) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Text('Rating', style: AppTextStyles.subheading),
                const Spacer(),
                RatingBarIndicator(
                  rating: worker.rating,
                  itemBuilder: (context, index) => const Icon(
                    Icons.star,
                    color: AppTheme.secondaryColor,
                  ),
                  itemCount: 5,
                  itemSize: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  worker.rating.toStringAsFixed(1),
                  style: AppTextStyles.headline,
                ),
              ],
            ),
            const SizedBox(height: 12),
            StreamBuilder<List<WorkerFeedback>>(
              stream: JeevikaFirebaseService.workerFeedbacksStream(widget.workerId),
              builder: (context, snapshot) {
                final totalReviews = snapshot.data?.length ?? 0;
                return Text(
                  '$totalReviews ${totalReviews == 1 ? 'review' : 'reviews'}',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppTheme.grey600,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbacksSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Feedback from Employers', style: AppTextStyles.subheading),
        const SizedBox(height: 16),
        StreamBuilder<List<WorkerFeedback>>(
          stream: JeevikaFirebaseService.workerFeedbacksStream(widget.workerId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final feedbacks = snapshot.data ?? [];

            if (feedbacks.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(Icons.comment_outlined, size: 48, color: AppTheme.grey400),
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
              );
            }

            return Column(
              children: feedbacks.map((feedback) => _buildFeedbackCard(feedback)).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildFeedbackCard(WorkerFeedback feedback) {
    return FutureBuilder<JeevikaUser?>(
      future: JeevikaFirebaseService.getJeevikaUser(feedback.employerId),
      builder: (context, snapshot) {
        final employerName = snapshot.data?.name ?? 'Employer';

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
                      child: Text(
                        employerName,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    RatingBarIndicator(
                      rating: feedback.rating,
                      itemBuilder: (context, index) => const Icon(
                        Icons.star,
                        color: AppTheme.secondaryColor,
                      ),
                      itemCount: 5,
                      itemSize: 16,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (feedback.comment.isNotEmpty)
                  Text(
                    feedback.comment,
                    style: AppTextStyles.bodyMedium,
                  ),
                const SizedBox(height: 8),
                Text(
                  _getTimeAgo(feedback.timestamp),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppTheme.grey600,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFeedbackForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 24),
        Text('Leave Feedback', style: AppTextStyles.subheading),
        const SizedBox(height: 16),
        Text('Rating', style: AppTextStyles.labelMedium),
        const SizedBox(height: 8),
        RatingBar.builder(
          initialRating: _selectedRating,
          minRating: 1,
          direction: Axis.horizontal,
          allowHalfRating: false,
          itemCount: 5,
          itemSize: 40,
          itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
          itemBuilder: (context, _) => const Icon(
            Icons.star,
            color: AppTheme.secondaryColor,
          ),
          onRatingUpdate: (rating) {
            setState(() => _selectedRating = rating);
          },
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _commentController,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Your feedback',
            hintText: 'Share your experience working with this worker...',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 24),
        CustomButton(
          text: 'Submit Feedback',
          onPressed: _isSubmittingFeedback ? null : _submitFeedback,
          isLoading: _isSubmittingFeedback,
        ),
      ],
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
