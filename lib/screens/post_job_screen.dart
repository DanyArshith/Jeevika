import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';
import '../models/jeevika_models.dart';
import '../providers/jeevika_providers.dart';
import '../services/voice_service.dart';
import '../services/location_service.dart';
import '../widgets/custom_button.dart';

class PostJobScreen extends StatefulWidget {
  final Job? existingJob;

  const PostJobScreen({super.key, this.existingJob});

  @override
  State<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends State<PostJobScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _wageController = TextEditingController();
  final _workersController = TextEditingController(text: '1');
  final _durationController = TextEditingController();
  
  String _selectedCategory = '';
  GeoPoint? _location;
  bool _isRecording = false;
  final VoiceService _voiceService = VoiceService();

  @override
  void initState() {
    super.initState();
    if (widget.existingJob != null) {
      _titleController.text = widget.existingJob!.title;
      _descriptionController.text = widget.existingJob!.description;
      _wageController.text = widget.existingJob!.wagePerDay.toString();
      _workersController.text = widget.existingJob!.workersNeeded.toString();
      _durationController.text = widget.existingJob!.duration ?? '';
      _selectedCategory = widget.existingJob!.category;
      _location = widget.existingJob!.location;
    }
    _getCurrentLocation();
    _voiceService.initializeTts();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _wageController.dispose();
    _workersController.dispose();
    _durationController.dispose();
    _voiceService.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    final position = await LocationService.getCurrentLocation();
    if (position != null) {
      setState(() {
        _location = LocationService.positionToGeoPoint(position);
      });
    }
  }

  Future<void> _startVoiceInput() async {
    setState(() => _isRecording = true);

    await _voiceService.listen(
      onResult: (text) {
        setState(() {
          _descriptionController.text = text;
          _isRecording = false;
        });
      },
      onListening: () {},
      onDone: () {
        setState(() => _isRecording = false);
      },
      onError: (error) {
        setState(() => _isRecording = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $error')),
        );
      },
    );
  }

  Future<void> _stopVoiceInput() async {
    await _voiceService.stopListening();
    setState(() => _isRecording = false);
  }

  Future<void> _saveJob() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category')),
      );
      return;
    }
    if (_location == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enable location')),
      );
      return;
    }

    final authProvider = Provider.of<JeevikaAuthProvider>(context, listen: false);
    final jobProvider = Provider.of<JobProvider>(context, listen: false);

    if (authProvider.user == null) return;

    final job = Job(
      jobId: widget.existingJob?.jobId ?? '',
      employerId: authProvider.user!.uid,
      title: _titleController.text.trim(),
      category: _selectedCategory,
      description: _descriptionController.text.trim(),
      wagePerDay: double.parse(_wageController.text),
      workersNeeded: int.parse(_workersController.text),
      location: _location,
      duration: _durationController.text.trim().isEmpty 
          ? null 
          : _durationController.text.trim(),
      createdAt: widget.existingJob?.createdAt ?? DateTime.now(),
      status: widget.existingJob?.status ?? 'open',
    );

    bool success;
    if (widget.existingJob != null) {
      success = await jobProvider.updateJob(job.jobId, job);
    } else {
      success = await jobProvider.createJob(job);
    }

    if (success && mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.existingJob != null 
                ? 'Job updated successfully' 
                : 'Job posted successfully',
          ),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            jobProvider.errorMessage ?? 'Failed to save job',
          ),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingJob != null ? 'Edit Job' : 'Post a Job'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Category Selection
              Text('Select Category', style: AppTextStyles.subheading),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: JobCategory.categories.map((category) {
                  final isSelected = _selectedCategory == category;
                  return InkWell(
                    onTap: () => setState(() => _selectedCategory = category),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primaryColor
                            : AppTheme.surfaceColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primaryColor
                              : AppTheme.grey300,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            JobCategory.categoryIcons[category] ?? '💼',
                            style: const TextStyle(fontSize: 20),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            category,
                            style: TextStyle(
                              color: isSelected
                                  ? AppTheme.onPrimaryColor
                                  : AppTheme.onSurfaceColor,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),

              // Title
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Job Title',
                  hintText: 'e.g., Farm Worker Needed',
                  prefixIcon: Icon(Icons.title_outlined),
                ),
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Please enter job title' : null,
              ),
              const SizedBox(height: 16),

              // Description with Voice Input
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Description',
                  hintText: 'Describe the job requirements...',
                  prefixIcon: const Icon(Icons.description_outlined),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _isRecording ? Icons.mic : Icons.mic_none,
                      color: _isRecording ? AppTheme.errorColor : null,
                    ),
                    onPressed: _isRecording ? _stopVoiceInput : _startVoiceInput,
                  ),
                ),
              ),
              if (_isRecording)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Listening...',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppTheme.errorColor,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),

              // Wage
              TextFormField(
                controller: _wageController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Wage per Day (₹)',
                  hintText: '500',
                  prefixIcon: Icon(Icons.currency_rupee_outlined),
                ),
                validator: (value) {
                  if (value?.isEmpty ?? true) return 'Please enter wage';
                  if (double.tryParse(value!) == null) return 'Invalid amount';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Workers Needed
              TextFormField(
                controller: _workersController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Number of Workers Needed',
                  hintText: '1',
                  prefixIcon: Icon(Icons.people_outline),
                ),
                validator: (value) {
                  if (value?.isEmpty ?? true) return 'Please enter number';
                  if (int.tryParse(value!) == null || int.parse(value) < 1) {
                    return 'At least 1 worker needed';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Duration
              TextFormField(
                controller: _durationController,
                decoration: const InputDecoration(
                  labelText: 'Duration (Optional)',
                  hintText: 'e.g., 3 days, 1 week',
                  prefixIcon: Icon(Icons.schedule_outlined),
                ),
              ),
              const SizedBox(height: 24),

              // Location
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    color: _location != null
                        ? AppTheme.successColor
                        : AppTheme.grey400,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _location != null
                        ? 'Location captured'
                        : 'Enable location',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: _location != null
                          ? AppTheme.successColor
                          : AppTheme.grey600,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _getCurrentLocation,
                    child: const Text('Update Location'),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Submit Button
              Consumer<JobProvider>(
                builder: (context, jobProvider, child) {
                  return CustomButton(
                    text: widget.existingJob != null ? 'Update Job' : 'Post Job',
                    onPressed: jobProvider.isLoading ? null : _saveJob,
                    isLoading: jobProvider.isLoading,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
