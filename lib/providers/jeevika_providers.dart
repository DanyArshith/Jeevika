import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../models/jeevika_models.dart';
import '../services/jeevika_firebase_service.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;

// Auth Provider for Jeevika
class JeevikaAuthProvider extends ChangeNotifier {
  auth.User? _user;
  bool _isLoading = false;
  String? _errorMessage;
  String? _verificationId;
  JeevikaUser? _jeevikaUser;

  auth.User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get verificationId => _verificationId;
  JeevikaUser? get jeevikaUser => _jeevikaUser;
  bool get isAuthenticated => _user != null;

  JeevikaAuthProvider() {
    _init();
  }

  void _init() {
    JeevikaFirebaseService.authStateChanges.listen((auth.User? user) {
      _user = user;
      if (user != null) {
        loadJeevikaUser(user.uid);
      }
      notifyListeners();
    });
  }

  Future<void> loadJeevikaUser(String userId) async {
    try {
      _jeevikaUser = await JeevikaFirebaseService.getJeevikaUser(userId);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    }
  }

  Future<void> verifyPhoneNumber(String phoneNumber) async {
    try {
      _setLoading(true);
      _clearError();

      await JeevikaFirebaseService.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        codeSent: (verificationId) {
          _verificationId = verificationId;
          _setLoading(false);
          notifyListeners();
        },
        verificationCompleted: () {
          _setLoading(false);
          notifyListeners();
        },
        verificationFailed: (error) {
          _setError(error);
          _setLoading(false);
        },
        codeAutoRetrievalTimeout: (verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
    }
  }

  Future<bool> signInWithPhoneNumber(String smsCode) async {
    try {
      if (_verificationId == null) return false;

      _setLoading(true);
      _clearError();

      final userCredential = await JeevikaFirebaseService.signInWithPhoneNumber(
        verificationId: _verificationId!,
        smsCode: smsCode,
      );

      if (userCredential != null) {
        _user = userCredential.user;
        if (_user != null) {
          await loadJeevikaUser(_user!.uid);
        }
        _setLoading(false);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  Future<bool> signUpWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      final userCredential = await JeevikaFirebaseService.signUpWithEmailPassword(
        email: email,
        password: password,
      );

      if (userCredential != null) {
        _user = userCredential.user;
        if (_user != null) {
          await loadJeevikaUser(_user!.uid);
        }
        _setLoading(false);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  Future<bool> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      final userCredential = await JeevikaFirebaseService.signInWithEmailPassword(
        email: email,
        password: password,
      );

      if (userCredential != null) {
        _user = userCredential.user;
        if (_user != null) {
          await loadJeevikaUser(_user!.uid);
        }
        _setLoading(false);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      _setLoading(true);
      _clearError();
      await JeevikaFirebaseService.sendPasswordResetEmail(email);
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> createUserProfile({
    required String name,
    required String role,
    String language = 'en',
    List<String> skills = const [],
    GeoPoint? location,
    String? phoneNumber,
    String? email,
  }) async {
    try {
      if (_user == null) return;

      _setLoading(true);
      _clearError();

      final jeevikaUser = JeevikaUser(
        userId: _user!.uid,
        name: name,
        role: role,
        language: language,
        skills: skills,
        location: location,
        phoneNumber: phoneNumber ?? _user!.phoneNumber,
        createdAt: DateTime.now(),
      );
      
      // Store email if provided
      if (email != null && email.isNotEmpty) {
        // Note: Email can be accessed via _user!.email
      }

      await JeevikaFirebaseService.createJeevikaUser(jeevikaUser);
      _jeevikaUser = jeevikaUser;
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    try {
      _setLoading(true);
      await JeevikaFirebaseService.signOut();
      _user = null;
      _jeevikaUser = null;
      _verificationId = null;
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _clearError();
  }
}

// Job Provider
class JobProvider extends ChangeNotifier {
  List<Job> _jobs = [];
  List<Job> _employerJobs = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _selectedCategory = '';
  GeoPoint? _currentLocation;
  double _searchRadius = 50.0; // km
  StreamSubscription<List<Job>>? _jobsSubscription;
  StreamSubscription<List<Job>>? _employerJobsSubscription;

  List<Job> get jobs => _jobs;
  List<Job> get employerJobs => _employerJobs;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get selectedCategory => _selectedCategory;
  GeoPoint? get currentLocation => _currentLocation;
  double get searchRadius => _searchRadius;

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
    loadJobs();
  }

  void setSearchRadius(double radius) {
    _searchRadius = radius;
    notifyListeners();
    loadJobs();
  }

  void setLocation(GeoPoint? location) {
    _currentLocation = location;
    notifyListeners();
    loadJobs();
  }

  Future<void> loadJobs() async {
    _setLoading(true);
    _clearError();

    await _jobsSubscription?.cancel();

    _jobsSubscription = JeevikaFirebaseService.jobsStream(
      category: _selectedCategory.isEmpty ? null : _selectedCategory,
      location: _currentLocation,
      radiusKm: _currentLocation != null ? _searchRadius : null,
    ).listen(
      (jobs) {
        _jobs = jobs;
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _isLoading = false;
        _setError(e.toString());
      },
    );
  }

  Future<void> loadEmployerJobs(String employerId) async {
    _setLoading(true);
    _clearError();

    await _employerJobsSubscription?.cancel();

    _employerJobsSubscription = JeevikaFirebaseService.employerJobsStream(employerId)
        .listen(
      (jobs) {
        _employerJobs = jobs;
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _isLoading = false;
        _setError(e.toString());
      },
    );
  }

  Future<bool> createJob(Job job) async {
    try {
      _setLoading(true);
      _clearError();

      await JeevikaFirebaseService.createJob(job);
      await loadEmployerJobs(job.employerId);
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  Future<bool> updateJob(String jobId, Job job) async {
    try {
      _setLoading(true);
      _clearError();

      await JeevikaFirebaseService.updateJob(jobId, job);
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  Future<bool> deleteJob(String jobId) async {
    try {
      _setLoading(true);
      _clearError();

      await JeevikaFirebaseService.deleteJob(jobId);
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  void clearFilters() {
    _selectedCategory = '';
    _currentLocation = null;
    notifyListeners();
    loadJobs();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _jobsSubscription?.cancel();
    _employerJobsSubscription?.cancel();
    super.dispose();
  }
}

// Application Provider
class ApplicationProvider extends ChangeNotifier {
  List<Application> _workerApplications = [];
  List<Application> _jobApplications = [];
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<List<Application>>? _workerApplicationsSubscription;
  StreamSubscription<List<Application>>? _jobApplicationsSubscription;

  List<Application> get workerApplications => _workerApplications;
  List<Application> get jobApplications => _jobApplications;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadWorkerApplications(String workerId) async {
    _setLoading(true);
    _clearError();

    await _workerApplicationsSubscription?.cancel();

    _workerApplicationsSubscription =
        JeevikaFirebaseService.workerApplicationsStream(workerId).listen(
      (applications) {
        _workerApplications = applications;
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _isLoading = false;
        _setError(e.toString());
      },
    );
  }

  Future<void> loadJobApplications(String jobId) async {
    _setLoading(true);
    _clearError();

    await _jobApplicationsSubscription?.cancel();

    _jobApplicationsSubscription =
        JeevikaFirebaseService.jobApplicationsStream(jobId).listen(
      (applications) {
        _jobApplications = applications;
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _isLoading = false;
        _setError(e.toString());
      },
    );
  }

  Future<bool> createApplication(Application application) async {
    try {
      _setLoading(true);
      _clearError();

      await JeevikaFirebaseService.createApplication(application);
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  Future<bool> updateApplicationStatus(
    String applicationId,
    String status, {
    String? jobTitle,
    String? employerName,
    String? workerId,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      await JeevikaFirebaseService.updateApplicationStatus(applicationId, status);

      // Create notification for worker if status is accepted or rejected
      if (workerId != null && (status == 'accepted' || status == 'rejected')) {
        final title = status == 'accepted' 
            ? 'Application Accepted' 
            : 'Application Rejected';
        final message = status == 'accepted'
            ? 'Your application for "$jobTitle" was accepted by $employerName'
            : 'Your application for "$jobTitle" was rejected by $employerName';

        await JeevikaFirebaseService.createNotification(
          AppNotification(
            notificationId: '',
            receiverId: workerId,
            title: title,
            message: message,
            timestamp: DateTime.now(),
            isRead: false,
          ),
        );
      }

      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  Future<bool> hasWorkerApplied(String workerId, String jobId) async {
    try {
      return await JeevikaFirebaseService.hasWorkerApplied(workerId, jobId);
    } catch (e) {
      return false;
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _workerApplicationsSubscription?.cancel();
    _jobApplicationsSubscription?.cancel();
    super.dispose();
  }
}

// Feedback Provider
class FeedbackProvider extends ChangeNotifier {
  List<JobFeedback> _userFeedbacks = [];
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<List<JobFeedback>>? _feedbacksSubscription;

  List<JobFeedback> get userFeedbacks => _userFeedbacks;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadUserFeedbacks(String userId) async {
    _setLoading(true);
    _clearError();

    await _feedbacksSubscription?.cancel();

    _feedbacksSubscription =
        JeevikaFirebaseService.userFeedbacksStream(userId).listen(
      (feedbacks) {
        _userFeedbacks = feedbacks;
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _isLoading = false;
        _setError(e.toString());
      },
    );
  }

  Future<bool> createFeedback(JobFeedback feedback) async {
    try {
      _setLoading(true);
      _clearError();

      await JeevikaFirebaseService.createFeedback(feedback);
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _feedbacksSubscription?.cancel();
    super.dispose();
  }
}

// Notification Provider
class NotificationProvider extends ChangeNotifier {
  List<AppNotification> _notifications = [];
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<List<AppNotification>>? _notificationsSubscription;

  List<AppNotification> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  Future<void> loadUserNotifications(String userId) async {
    _setLoading(true);
    _clearError();

    await _notificationsSubscription?.cancel();

    _notificationsSubscription =
        JeevikaFirebaseService.userNotificationsStream(userId).listen(
      (notifications) {
        _notifications = notifications;
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _isLoading = false;
        _setError(e.toString());
      },
    );
  }

  Future<bool> markAsRead(String notificationId) async {
    try {
      await JeevikaFirebaseService.markNotificationAsRead(notificationId);
      
      // Update local state
      final index = _notifications.indexWhere((n) => n.notificationId == notificationId);
      if (index != -1) {
        _notifications[index] = _notifications[index].copyWith(isRead: true);
        notifyListeners();
      }
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<bool> markAllAsRead(String userId) async {
    try {
      await JeevikaFirebaseService.markAllNotificationsAsRead(userId);
      
      // Update local state
      _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _notificationsSubscription?.cancel();
    super.dispose();
  }
}
