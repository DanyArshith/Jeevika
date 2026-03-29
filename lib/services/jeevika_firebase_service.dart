import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import '../models/jeevika_models.dart';

// Note: WorkerFeedback, Notification, and Application are imported via jeevika_models.dart

class JeevikaFirebaseService {
  static final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Auth methods
  static auth.User? get currentUser => _auth.currentUser;
  static Stream<auth.User?> get authStateChanges => _auth.authStateChanges();

  // Phone Authentication
  static Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required Function(String) codeSent,
    required Function() verificationCompleted,
    required Function(String) verificationFailed,
    required Function(String) codeAutoRetrievalTimeout,
  }) async {
    try {
      // For web, Firebase will automatically use reCAPTCHA from the container in HTML
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (auth.PhoneAuthCredential credential) async {
          // Auto sign-in if verification completes automatically
          try {
            await _auth.signInWithCredential(credential);
            verificationCompleted();
          } catch (e) {
            verificationFailed('Auto verification failed: $e');
          }
        },
        verificationFailed: (auth.FirebaseAuthException e) {
          String errorMessage = 'Verification failed';
          if (e.code == 'invalid-phone-number') {
            errorMessage = 'Invalid phone number format. Please include country code (e.g., +91)';
          } else if (e.code == 'too-many-requests') {
            errorMessage = 'Too many requests. Please try again later';
          } else if (e.code == 'quota-exceeded') {
            errorMessage = 'SMS quota exceeded. Please try again later';
          } else if (e.code == 'missing-phone-number') {
            errorMessage = 'Please enter a phone number';
          } else {
            errorMessage = e.message ?? 'Verification failed: ${e.code}';
          }
          verificationFailed(errorMessage);
        },
        codeSent: (String verificationId, int? resendToken) {
          codeSent(verificationId);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          codeAutoRetrievalTimeout(verificationId);
        },
        timeout: const Duration(seconds: 60),
      );
    } catch (e) {
      verificationFailed('Error starting verification: $e');
    }
  }

  static Future<auth.UserCredential?> signInWithPhoneNumber({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      final credential = auth.PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      return await _auth.signInWithCredential(credential);
    } catch (e) {
      throw Exception('Phone sign in failed: $e');
    }
  }

  // JeevikaUser methods
  static Future<JeevikaUser?> getJeevikaUser(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return JeevikaUser.fromMap(doc.data()!, doc.id);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get user data: $e');
    }
  }

  static Stream<JeevikaUser?> jeevikaUserStream(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .snapshots()
        .map((doc) => doc.exists ? JeevikaUser.fromMap(doc.data()!, doc.id) : null);
  }

  static Future<void> createJeevikaUser(JeevikaUser user) async {
    try {
      await _firestore.collection('users').doc(user.userId).set(user.toMap());
    } catch (e) {
      throw Exception('Failed to create user: $e');
    }
  }

  static Future<void> updateJeevikaUser(JeevikaUser user) async {
    try {
      await _firestore.collection('users').doc(user.userId).update(user.toMap());
    } catch (e) {
      throw Exception('Failed to update user: $e');
    }
  }

  // Job methods
  static Stream<List<Job>> jobsStream({
    String? category,
    String? status,
    GeoPoint? location,
    double? radiusKm,
  }) {
    Query<Map<String, dynamic>> query = _firestore
        .collection('jobs');

    if (category != null && category.isNotEmpty) {
      query = query.where('category', isEqualTo: category);
    }

    return query.snapshots().map((snapshot) {
      List<Job> jobs = snapshot.docs
          .map((doc) => Job.fromMap(doc.data(), doc.id))
          .toList();

      // Filter by location if provided
      if (location != null && radiusKm != null) {
        jobs = jobs.where((job) {
          if (job.location == null) return false;
          final distance = Geolocator.distanceBetween(
            location.latitude,
            location.longitude,
            job.location!.latitude,
            job.location!.longitude,
          ) / 1000; // Convert to km
          return distance <= radiusKm;
        }).toList();
      }

      // Sort by creation date (newest first)
      jobs.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return jobs;
    });
  }

  static Future<List<Job>> getJobs({
    String? category,
    GeoPoint? location,
    double? radiusKm,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection('jobs');

      if (category != null && category.isNotEmpty) {
        query = query.where('category', isEqualTo: category);
      }

      final snapshot = await query.get();
      List<Job> jobs = snapshot.docs
          .map((doc) => Job.fromMap(doc.data(), doc.id))
          .toList();

      // Filter by location if provided
      if (location != null && radiusKm != null) {
        jobs = jobs.where((job) {
          if (job.location == null) return false;
          final distance = Geolocator.distanceBetween(
            location.latitude,
            location.longitude,
            job.location!.latitude,
            job.location!.longitude,
          ) / 1000; // Convert to km
          return distance <= radiusKm;
        }).toList();
      }

      jobs.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return jobs;
    } catch (e) {
      throw Exception('Failed to get jobs: $e');
    }
  }

  static Future<Job?> getJobById(String jobId) async {
    try {
      final doc = await _firestore.collection('jobs').doc(jobId).get();
      if (doc.exists) {
        return Job.fromMap(doc.data()!, doc.id);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get job: $e');
    }
  }

  static Stream<Job?> jobStream(String jobId) {
    return _firestore
        .collection('jobs')
        .doc(jobId)
        .snapshots()
        .map((doc) => doc.exists ? Job.fromMap(doc.data()!, doc.id) : null);
  }

  static Future<String> createJob(Job job) async {
    try {
      final docRef = await _firestore.collection('jobs').add(job.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create job: $e');
    }
  }

  static Future<void> updateJob(String jobId, Job job) async {
    try {
      await _firestore.collection('jobs').doc(jobId).update(job.toMap());
    } catch (e) {
      throw Exception('Failed to update job: $e');
    }
  }

  static Future<void> deleteJob(String jobId) async {
    try {
      await _firestore.collection('jobs').doc(jobId).update({'status': 'cancelled'});
    } catch (e) {
      throw Exception('Failed to delete job: $e');
    }
  }

  static Stream<List<Job>> employerJobsStream(String employerId) {
    return _firestore
        .collection('jobs')
        .where('employerId', isEqualTo: employerId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Job.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Application methods
  static Future<String> createApplication(Application application) async {
    try {
      // Check for duplicate application
      final existing = await hasWorkerApplied(application.workerId, application.jobId);
      if (existing) {
        throw Exception('You have already applied for this job');
      }

      final docRef = await _firestore.collection('applications').add(application.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create application: $e');
    }
  }

  static Stream<List<Application>> workerApplicationsStream(String workerId) {
    return _firestore
        .collection('applications')
        .where('workerId', isEqualTo: workerId)
        .snapshots()
        .map((snapshot) {
          final applications = snapshot.docs
              .map((doc) => Application.fromMap(doc.data(), doc.id))
              .toList();
          // Sort in memory by timestamp descending
          applications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return applications;
        });
  }

  static Future<List<Application>> getWorkerApplications(String workerId) async {
    try {
      final snapshot = await _firestore
          .collection('applications')
          .where('workerId', isEqualTo: workerId)
          .get();

      final applications = snapshot.docs
          .map((doc) => Application.fromMap(doc.data(), doc.id))
          .toList();
      
      // Sort in memory by timestamp descending
      applications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      
      return applications;
    } catch (e) {
      throw Exception('Failed to get applications: $e');
    }
  }

  static Stream<List<Application>> jobApplicationsStream(String jobId) {
    return _firestore
        .collection('applications')
        .where('jobId', isEqualTo: jobId)
        .snapshots()
        .map((snapshot) {
          final applications = snapshot.docs
              .map((doc) => Application.fromMap(doc.data(), doc.id))
              .toList();
          // Sort in memory by timestamp descending
          applications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return applications;
        });
  }

  static Future<List<Application>> getJobApplications(String jobId) async {
    try {
      final snapshot = await _firestore
          .collection('applications')
          .where('jobId', isEqualTo: jobId)
          .get();

      final applications = snapshot.docs
          .map((doc) => Application.fromMap(doc.data(), doc.id))
          .toList();
      
      // Sort in memory by timestamp descending
      applications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      
      return applications;
    } catch (e) {
      throw Exception('Failed to get job applications: $e');
    }
  }

  static Future<void> updateApplicationStatus(
    String applicationId,
    String status,
  ) async {
    try {
      await _firestore.collection('applications').doc(applicationId).update({
        'status': status,
      });
    } catch (e) {
      throw Exception('Failed to update application: $e');
    }
  }

  static Future<bool> hasWorkerApplied(String workerId, String jobId) async {
    try {
      final snapshot = await _firestore
          .collection('applications')
          .where('workerId', isEqualTo: workerId)
          .where('jobId', isEqualTo: jobId)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // Notification methods
  static Future<String> createNotification(AppNotification notification) async {
    try {
      final docRef = await _firestore.collection('notifications').add(notification.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create notification: $e');
    }
  }

  static Stream<List<AppNotification>> userNotificationsStream(String userId) {
    return _firestore
        .collection('notifications')
        .where('receiverId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final notifications = snapshot.docs
              .map((doc) => AppNotification.fromMap(doc.data(), doc.id))
              .toList();
          // Sort in memory by timestamp descending
          notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return notifications;
        });
  }

  static Future<List<AppNotification>> getUserNotifications(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('notifications')
          .where('receiverId', isEqualTo: userId)
          .get();

      final notifications = snapshot.docs
          .map((doc) => AppNotification.fromMap(doc.data(), doc.id))
          .toList();
      
      // Sort in memory by timestamp descending
      notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      
      return notifications;
    } catch (e) {
      throw Exception('Failed to get notifications: $e');
    }
  }

  static Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).update({
        'isRead': true,
      });
    } catch (e) {
      throw Exception('Failed to mark notification as read: $e');
    }
  }

  static Future<void> markAllNotificationsAsRead(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('notifications')
          .where('receiverId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      final batch = _firestore.batch();
      for (var doc in snapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (e) {
      throw Exception('Failed to mark all notifications as read: $e');
    }
  }

  // Worker Feedback methods
  static Future<String> createWorkerFeedback(WorkerFeedback feedback) async {
    try {
      final docRef = await _firestore.collection('feedbacks').add(feedback.toMap());

      // Recalculate worker's average rating
      await _updateWorkerRating(feedback.workerId);

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create feedback: $e');
    }
  }

  static Future<void> _updateWorkerRating(String workerId) async {
    try {
      final feedbacksSnapshot = await _firestore
          .collection('feedbacks')
          .where('workerId', isEqualTo: workerId)
          .get();

      if (feedbacksSnapshot.docs.isEmpty) {
        await _firestore.collection('users').doc(workerId).update({
          'rating': 0.0,
          'totalReviews': 0,
        });
        return;
      }

      double totalRating = 0.0;
      for (var doc in feedbacksSnapshot.docs) {
        final data = doc.data();
        totalRating += (data['rating'] ?? 0.0).toDouble();
      }

      final averageRating = totalRating / feedbacksSnapshot.docs.length;

      await _firestore.collection('users').doc(workerId).update({
        'rating': averageRating,
        'totalReviews': feedbacksSnapshot.docs.length,
      });
    } catch (e) {
      // Silent fail - rating update is not critical
      print('Failed to update worker rating: $e');
    }
  }

  static Stream<List<WorkerFeedback>> workerFeedbacksStream(String workerId) {
    return _firestore
        .collection('feedbacks')
        .where('workerId', isEqualTo: workerId)
        .snapshots()
        .map((snapshot) {
          final feedbacks = snapshot.docs
              .map((doc) => WorkerFeedback.fromMap(doc.data(), doc.id))
              .toList();
          // Sort in memory by timestamp descending
          feedbacks.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return feedbacks;
        });
  }

  static Future<List<WorkerFeedback>> getWorkerFeedbacks(String workerId) async {
    try {
      final snapshot = await _firestore
          .collection('feedbacks')
          .where('workerId', isEqualTo: workerId)
          .get();

      final feedbacks = snapshot.docs
          .map((doc) => WorkerFeedback.fromMap(doc.data(), doc.id))
          .toList();
      
      // Sort in memory by timestamp descending
      feedbacks.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      
      return feedbacks;
    } catch (e) {
      throw Exception('Failed to get worker feedbacks: $e');
    }
  }

  // Feedback methods
  static Future<String> createFeedback(JobFeedback feedback) async {
    try {
      final docRef = await _firestore.collection('feedback').add(feedback.toMap());

      // Update user rating
      await _updateUserRating(feedback.toUserId);

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create feedback: $e');
    }
  }

  static Future<void> _updateUserRating(String userId) async {
    try {
      final feedbacksSnapshot = await _firestore
          .collection('feedback')
          .where('toUserId', isEqualTo: userId)
          .get();

      if (feedbacksSnapshot.docs.isEmpty) return;

      double totalRating = 0.0;
      for (var doc in feedbacksSnapshot.docs) {
        final data = doc.data();
        totalRating += (data['rating'] ?? 0.0).toDouble();
      }

      final averageRating = totalRating / feedbacksSnapshot.docs.length;

      await _firestore.collection('users').doc(userId).update({
        'rating': averageRating,
      });
    } catch (e) {
      // Silent fail - rating update is not critical
    }
  }

  static Stream<List<JobFeedback>> userFeedbacksStream(String userId) {
    return _firestore
        .collection('feedback')
        .where('toUserId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => JobFeedback.fromMap(doc.data(), doc.id))
            .toList());
  }

  static Future<List<JobFeedback>> getUserFeedbacks(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('feedback')
          .where('toUserId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => JobFeedback.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw Exception('Failed to get feedbacks: $e');
    }
  }

  static Stream<List<JobFeedback>> jobFeedbacksStream(String jobId) {
    return _firestore
        .collection('feedback')
        .where('jobId', isEqualTo: jobId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => JobFeedback.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Statistics methods
  static Future<Map<String, int>> getWorkerStats(String workerId) async {
    try {
      final applicationsSnapshot = await _firestore
          .collection('applications')
          .where('workerId', isEqualTo: workerId)
          .get();

      final completedJobs = applicationsSnapshot.docs
          .where((doc) => doc.data()['status'] == 'completed')
          .length;

      final activeJobs = applicationsSnapshot.docs
          .where((doc) => doc.data()['status'] == 'accepted')
          .length;

      return {
        'totalApplications': applicationsSnapshot.docs.length,
        'completedJobs': completedJobs,
        'activeJobs': activeJobs,
      };
    } catch (e) {
      throw Exception('Failed to get worker stats: $e');
    }
  }

  static Future<Map<String, int>> getEmployerStats(String employerId) async {
    try {
      final jobsSnapshot = await _firestore
          .collection('jobs')
          .where('employerId', isEqualTo: employerId)
          .get();

      final applicationsSnapshot = await _firestore
          .collection('applications')
          .where('jobId', whereIn: jobsSnapshot.docs.map((doc) => doc.id).toList())
          .get();

      final totalJobs = jobsSnapshot.docs.length;
      final completedJobs = jobsSnapshot.docs
          .where((doc) => doc.data()['status'] == 'completed')
          .length;
      final totalApplications = applicationsSnapshot.docs.length;
      final acceptedApplications = applicationsSnapshot.docs
          .where((doc) => doc.data()['status'] == 'accepted')
          .length;

      return {
        'totalJobs': totalJobs,
        'completedJobs': completedJobs,
        'totalApplications': totalApplications,
        'workersHired': acceptedApplications,
      };
    } catch (e) {
      throw Exception('Failed to get employer stats: $e');
    }
  }

  // Email/Password Authentication (Alternative to Phone Auth)
  static Future<auth.UserCredential?> signUpWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      throw Exception('Email sign up failed: $e');
    }
  }

  static Future<auth.UserCredential?> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      throw Exception('Email sign in failed: $e');
    }
  }

  static Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw Exception('Sign out failed: $e');
    }
  }

  static Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      throw Exception('Failed to send password reset email: $e');
    }
  }
}
