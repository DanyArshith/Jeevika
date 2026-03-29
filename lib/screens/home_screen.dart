import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/jeevika_providers.dart';
import '../theme/app_theme.dart';
import '../models/jeevika_models.dart';
import '../widgets/job_card.dart';
import '../services/location_service.dart';
import '../services/jeevika_firebase_service.dart';
import 'job_details_screen.dart';
import 'post_job_screen.dart';
import 'applications_screen.dart';
import 'applicants_list_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _loadData() {
    final authProvider = Provider.of<JeevikaAuthProvider>(context, listen: false);
    final jobProvider = Provider.of<JobProvider>(context, listen: false);

    if (authProvider.isAuthenticated && authProvider.jeevikaUser != null) {
      // Get user location and load jobs
      _updateLocationAndLoadJobs();

      // Load employer jobs if user is employer
      if (authProvider.jeevikaUser!.role == 'employer') {
        jobProvider.loadEmployerJobs(authProvider.user!.uid);
      }
    } else {
      jobProvider.loadJobs();
    }
  }

  Future<void> _updateLocationAndLoadJobs() async {
    final jobProvider = Provider.of<JobProvider>(context, listen: false);
    final position = await LocationService.getCurrentLocation();
    
    if (position != null) {
      jobProvider.setLocation(
        LocationService.positionToGeoPoint(position),
      );
    }
    
    jobProvider.loadJobs();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildJobsTab(),
          if (Provider.of<JeevikaAuthProvider>(context, listen: false)
                  .jeevikaUser
                  ?.role ==
              'worker')
            _buildApplicationsTab()
          else
            _buildMyJobsTab(),
          _buildProfileTab(),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
      floatingActionButton: _selectedIndex == 0 &&
              Provider.of<JeevikaAuthProvider>(context, listen: false)
                      .jeevikaUser
                      ?.role ==
                  'employer'
          ? FloatingActionButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const PostJobScreen(),
                  ),
                );
              },
              backgroundColor: AppTheme.primaryColor,
              child: const Icon(Icons.add, color: AppTheme.onPrimaryColor),
            )
          : null,
    );
  }

  Widget _buildBottomNav() {
    final authProvider = Provider.of<JeevikaAuthProvider>(context);
    final isWorker = authProvider.jeevikaUser?.role == 'worker';

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                icon: Icons.home_outlined,
                selectedIcon: Icons.home,
                label: 'Jobs',
                index: 0,
              ),
              _buildNavItem(
                icon: isWorker
                    ? Icons.work_outline
                    : Icons.business_center_outlined,
                selectedIcon:
                    isWorker ? Icons.work : Icons.business_center,
                label: isWorker ? 'Applications' : 'My Jobs',
                index: 1,
              ),
              _buildNavItem(
                icon: Icons.person_outline,
                selectedIcon: Icons.person,
                label: 'Profile',
                index: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required IconData selectedIcon,
    required String label,
    required int index,
  }) {
    final isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () => setState(() => _selectedIndex = index),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryColor.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? selectedIcon : icon,
              color:
                  isSelected ? AppTheme.primaryColor : AppTheme.grey600,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color:
                    isSelected ? AppTheme.primaryColor : AppTheme.grey600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJobsTab() {
    return Consumer2<JobProvider, JeevikaAuthProvider>(
      builder: (context, jobProvider, authProvider, child) {
        return RefreshIndicator(
          onRefresh: () async {
            await _updateLocationAndLoadJobs();
          },
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverAppBar(
                expandedHeight: 100,
                floating: true,
                pinned: true,
                backgroundColor: AppTheme.surfaceColor,
                elevation: 0,
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
                  title: Text(
                    'Discover Jobs',
                    style: TextStyle(
                      color: AppTheme.grey900,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: _buildFilters(jobProvider),
                ),
              ),
              if (jobProvider.isLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (jobProvider.errorMessage != null)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          jobProvider.errorMessage!,
                          style: AppTextStyles.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => jobProvider.loadJobs(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (jobProvider.jobs.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.work_off_outlined,
                          size: 64,
                          color: AppTheme.grey400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No jobs found',
                          style: AppTextStyles.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Try adjusting your filters',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppTheme.grey600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final job = jobProvider.jobs[index];
                        double? distance;
                        if (authProvider.jeevikaUser?.location != null &&
                            job.location != null) {
                          distance = LocationService.calculateDistance(
                            authProvider.jeevikaUser!.location!,
                            job.location!,
                          );
                        }
                        return JobCard(
                          job: job,
                          distance: distance,
                          showApplicantsButton: false, // Hide on discover page
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) =>
                                    JobDetailsScreen(job: job),
                              ),
                            );
                          },
                        );
                      },
                      childCount: jobProvider.jobs.length,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilters(JobProvider jobProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: JobCategory.categories.length,
            itemBuilder: (context, index) {
              final category = JobCategory.categories[index];
              final isSelected = jobProvider.selectedCategory == category;

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: () => jobProvider.setCategory(
                    isSelected ? '' : category,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color:
                          isSelected ? AppTheme.primaryColor : AppTheme.surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.primaryColor
                            : AppTheme.grey300,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          JobCategory.categoryIcons[category] ?? '💼',
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          category,
                          style: TextStyle(
                            color: isSelected
                                ? AppTheme.onPrimaryColor
                                : AppTheme.grey700,
                            fontSize: 14,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildApplicationsTab() {
    return const ApplicationsScreen();
  }

  Widget _buildMyJobsTab() {
    return Consumer<JobProvider>(
      builder: (context, jobProvider, child) {
        return CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 100,
              floating: true,
              pinned: true,
              backgroundColor: AppTheme.surfaceColor,
              elevation: 0,
              flexibleSpace: FlexibleSpaceBar(
                titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
                title: Text(
                  'My Jobs',
                  style: TextStyle(
                    color: AppTheme.grey900,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ),
            if (jobProvider.employerJobs.isEmpty && !jobProvider.isLoading)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.business_center_outlined,
                        size: 64,
                        color: AppTheme.grey400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'You have not posted any jobs yet',
                        style: AppTextStyles.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tap the + button to post your first job',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppTheme.grey600,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final job = jobProvider.employerJobs[index];
                      return MyJobCard(job: job);
                    },
                    childCount: jobProvider.employerJobs.length,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildProfileTab() {
    return const ProfileScreen();
  }
}

class MyJobCard extends StatefulWidget {
  final Job job;

  const MyJobCard({super.key, required this.job});

  @override
  State<MyJobCard> createState() => _MyJobCardState();
}

class _MyJobCardState extends State<MyJobCard> {
  Stream<int>? _applicantCountStream;

  @override
  void initState() {
    super.initState();
    _applicantCountStream = JeevikaFirebaseService.jobApplicationsStream(widget.job.jobId)
        .map((applications) => applications.length);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _applicantCountStream,
      builder: (context, snapshot) {
        final applicantCount = snapshot.data ?? 0;
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Column(
            children: [
              JobCard(
                job: widget.job,
                showApplicantsButton: false, // Show on My Jobs page
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => JobDetailsScreen(job: widget.job),
                    ),
                  );
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: [
                    Icon(
                      Icons.people_outline,
                      size: 18,
                      color: AppTheme.primaryColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$applicantCount ${applicantCount == 1 ? 'applicant' : 'applicants'}',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) =>
                                ApplicantsListScreen(job: widget.job),
                          ),
                        );
                      },
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: const Text('View Applicants'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}