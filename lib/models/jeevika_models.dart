import 'package:cloud_firestore/cloud_firestore.dart';

// User Model for Jeevika
class JeevikaUser {
  final String userId;
  final String name;
  final String role; // "worker" | "employer"
  final String language;
  final List<String> skills;
  final GeoPoint? location;
  final double rating;
  final DateTime createdAt;
  final String? phoneNumber;

  JeevikaUser({
    required this.userId,
    required this.name,
    required this.role,
    this.language = 'en',
    this.skills = const [],
    this.location,
    this.rating = 0.0,
    required this.createdAt,
    this.phoneNumber,
  });

  factory JeevikaUser.fromMap(Map<String, dynamic> map, String id) {
    return JeevikaUser(
      userId: id,
      name: map['name'] ?? '',
      role: map['role'] ?? 'worker',
      language: map['language'] ?? 'en',
      skills: List<String>.from(map['skills'] ?? []),
      location: map['location'] is GeoPoint ? map['location'] : null,
      rating: (map['rating'] ?? 0.0).toDouble(),
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] is Timestamp
              ? (map['createdAt'] as Timestamp).toDate()
              : DateTime.fromMillisecondsSinceEpoch(map['createdAt']))
          : DateTime.now(),
      phoneNumber: map['phoneNumber'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'role': role,
      'language': language,
      'skills': skills,
      'location': location,
      'rating': rating,
      'createdAt': Timestamp.fromDate(createdAt),
      'phoneNumber': phoneNumber,
    };
  }

  // Additional fields for extended schema
  String? get email => null; // Can be accessed via Firebase Auth
  int get totalReviews => 0; // Will be calculated from feedbacks

  JeevikaUser copyWith({
    String? userId,
    String? name,
    String? role,
    String? language,
    List<String>? skills,
    GeoPoint? location,
    double? rating,
    DateTime? createdAt,
    String? phoneNumber,
  }) {
    return JeevikaUser(
      userId: userId ?? this.userId,
      name: name ?? this.name,
      role: role ?? this.role,
      language: language ?? this.language,
      skills: skills ?? this.skills,
      location: location ?? this.location,
      rating: rating ?? this.rating,
      createdAt: createdAt ?? this.createdAt,
      phoneNumber: phoneNumber ?? this.phoneNumber,
    );
  }

  @override
  String toString() {
    return 'JeevikaUser(userId: $userId, name: $name, role: $role)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is JeevikaUser && other.userId == userId;
  }

  @override
  int get hashCode => userId.hashCode;
}

// Job Model
class Job {
  final String jobId;
  final String employerId;
  final String title;
  final String category;
  final String description;
  final double wagePerDay;
  final int workersNeeded;
  final GeoPoint? location;
  final String status; // "open", "filled", "completed", "cancelled"
  final DateTime createdAt;
  final String? duration; // e.g., "1 day", "3 days", "1 week"

  Job({
    required this.jobId,
    required this.employerId,
    required this.title,
    required this.category,
    required this.description,
    required this.wagePerDay,
    required this.workersNeeded,
    this.location,
    this.status = 'open',
    required this.createdAt,
    this.duration,
  });

  factory Job.fromMap(Map<String, dynamic> map, String id) {
    return Job(
      jobId: id,
      employerId: map['employerId'] ?? '',
      title: map['title'] ?? '',
      category: map['category'] ?? '',
      description: map['description'] ?? '',
      wagePerDay: (map['wagePerDay'] ?? 0.0).toDouble(),
      workersNeeded: map['workersNeeded'] ?? 1,
      location: map['location'] is GeoPoint ? map['location'] : null,
      status: map['status'] ?? 'open',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] is Timestamp
              ? (map['createdAt'] as Timestamp).toDate()
              : DateTime.fromMillisecondsSinceEpoch(map['createdAt']))
          : DateTime.now(),
      duration: map['duration'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'employerId': employerId,
      'title': title,
      'category': category,
      'description': description,
      'wagePerDay': wagePerDay,
      'workersNeeded': workersNeeded,
      'location': location,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'duration': duration,
    };
  }

  Job copyWith({
    String? jobId,
    String? employerId,
    String? title,
    String? category,
    String? description,
    double? wagePerDay,
    int? workersNeeded,
    GeoPoint? location,
    String? status,
    DateTime? createdAt,
    String? duration,
  }) {
    return Job(
      jobId: jobId ?? this.jobId,
      employerId: employerId ?? this.employerId,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      wagePerDay: wagePerDay ?? this.wagePerDay,
      workersNeeded: workersNeeded ?? this.workersNeeded,
      location: location ?? this.location,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      duration: duration ?? this.duration,
    );
  }

  @override
  String toString() {
    return 'Job(jobId: $jobId, title: $title, category: $category)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Job && other.jobId == jobId;
  }

  @override
  int get hashCode => jobId.hashCode;
}

// Application Model
class Application {
  final String applicationId;
  final String jobId;
  final String workerId;
  final String employerId;
  final String status; // "pending", "accepted", "rejected", "completed"
  final DateTime timestamp;
  final String workerName;
  final String workerPhone;

  Application({
    required this.applicationId,
    required this.jobId,
    required this.workerId,
    required this.employerId,
    this.status = 'pending',
    required this.timestamp,
    required this.workerName,
    required this.workerPhone,
  });

  factory Application.fromMap(Map<String, dynamic> map, String id) {
    return Application(
      applicationId: id,
      jobId: map['jobId'] ?? '',
      workerId: map['workerId'] ?? '',
      employerId: map['employerId'] ?? '',
      status: map['status'] ?? 'pending',
      timestamp: map['timestamp'] != null
          ? (map['timestamp'] is Timestamp
              ? (map['timestamp'] as Timestamp).toDate()
              : (map['appliedAt'] is Timestamp
                  ? (map['appliedAt'] as Timestamp).toDate()
                  : DateTime.fromMillisecondsSinceEpoch(
                      map['timestamp'] ?? map['appliedAt'] ?? 0)))
          : DateTime.now(),
      workerName: map['workerName'] ?? '',
      workerPhone: map['workerPhone'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'jobId': jobId,
      'workerId': workerId,
      'employerId': employerId,
      'status': status,
      'timestamp': Timestamp.fromDate(timestamp),
      'workerName': workerName,
      'workerPhone': workerPhone,
    };
  }

  Application copyWith({
    String? applicationId,
    String? jobId,
    String? workerId,
    String? employerId,
    String? status,
    DateTime? timestamp,
    String? workerName,
    String? workerPhone,
  }) {
    return Application(
      applicationId: applicationId ?? this.applicationId,
      jobId: jobId ?? this.jobId,
      workerId: workerId ?? this.workerId,
      employerId: employerId ?? this.employerId,
      status: status ?? this.status,
      timestamp: timestamp ?? this.timestamp,
      workerName: workerName ?? this.workerName,
      workerPhone: workerPhone ?? this.workerPhone,
    );
  }

  @override
  String toString() {
    return 'Application(applicationId: $applicationId, jobId: $jobId, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Application && other.applicationId == applicationId;
  }

  @override
  int get hashCode => applicationId.hashCode;
}

// Feedback Model (for worker ratings)
class WorkerFeedback {
  final String feedbackId;
  final String workerId;
  final String employerId;
  final double rating;
  final String comment;
  final DateTime timestamp;
  final String? jobId; // Optional: related job ID

  WorkerFeedback({
    required this.feedbackId,
    required this.workerId,
    required this.employerId,
    required this.rating,
    required this.comment,
    required this.timestamp,
    this.jobId,
  });

  factory WorkerFeedback.fromMap(Map<String, dynamic> map, String id) {
    return WorkerFeedback(
      feedbackId: id,
      workerId: map['workerId'] ?? '',
      employerId: map['employerId'] ?? '',
      rating: (map['rating'] ?? 0.0).toDouble(),
      comment: map['comment'] ?? '',
      timestamp: map['timestamp'] != null
          ? (map['timestamp'] is Timestamp
              ? (map['timestamp'] as Timestamp).toDate()
              : DateTime.fromMillisecondsSinceEpoch(map['timestamp']))
          : DateTime.now(),
      jobId: map['jobId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'workerId': workerId,
      'employerId': employerId,
      'rating': rating,
      'comment': comment,
      'timestamp': Timestamp.fromDate(timestamp),
      if (jobId != null) 'jobId': jobId,
    };
  }

  @override
  String toString() {
    return 'WorkerFeedback(feedbackId: $feedbackId, rating: $rating)';
  }
}

// Job Feedback Model (kept for backward compatibility)
class JobFeedback {
  final String feedbackId;
  final String jobId;
  final String fromUserId;
  final String toUserId;
  final double rating;
  final String comment;
  final DateTime createdAt;

  JobFeedback({
    required this.feedbackId,
    required this.jobId,
    required this.fromUserId,
    required this.toUserId,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory JobFeedback.fromMap(Map<String, dynamic> map, String id) {
    return JobFeedback(
      feedbackId: id,
      jobId: map['jobId'] ?? '',
      fromUserId: map['fromUserId'] ?? '',
      toUserId: map['toUserId'] ?? '',
      rating: (map['rating'] ?? 0.0).toDouble(),
      comment: map['comment'] ?? '',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] is Timestamp
              ? (map['createdAt'] as Timestamp).toDate()
              : DateTime.fromMillisecondsSinceEpoch(map['createdAt']))
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'jobId': jobId,
      'fromUserId': fromUserId,
      'toUserId': toUserId,
      'rating': rating,
      'comment': comment,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  @override
  String toString() {
    return 'JobFeedback(feedbackId: $feedbackId, rating: $rating)';
  }
}

// App Notification Model (renamed from Notification to avoid conflict)
class AppNotification {
  final String notificationId;
  final String receiverId;
  final String title;
  final String message;
  final DateTime timestamp;
  final bool isRead;

  AppNotification({
    required this.notificationId,
    required this.receiverId,
    required this.title,
    required this.message,
    required this.timestamp,
    this.isRead = false,
  });

  factory AppNotification.fromMap(Map<String, dynamic> map, String id) {
    return AppNotification(
      notificationId: id,
      receiverId: map['receiverId'] ?? '',
      title: map['title'] ?? '',
      message: map['message'] ?? '',
      timestamp: map['timestamp'] != null
          ? (map['timestamp'] is Timestamp
              ? (map['timestamp'] as Timestamp).toDate()
              : DateTime.fromMillisecondsSinceEpoch(map['timestamp']))
          : DateTime.now(),
      isRead: map['isRead'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'receiverId': receiverId,
      'title': title,
      'message': message,
      'timestamp': Timestamp.fromDate(timestamp),
      'isRead': isRead,
    };
  }

  AppNotification copyWith({
    String? notificationId,
    String? receiverId,
    String? title,
    String? message,
    DateTime? timestamp,
    bool? isRead,
  }) {
    return AppNotification(
      notificationId: notificationId ?? this.notificationId,
      receiverId: receiverId ?? this.receiverId,
      title: title ?? this.title,
      message: message ?? this.message,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
    );
  }

  @override
  String toString() {
    return 'AppNotification(notificationId: $notificationId, title: $title)';
  }
}

// Job Categories with Icons
class JobCategory {
  static const List<String> categories = [
    'Farming',
    'Construction',
    'Fishing',
    'Domestic Work',
    'Transportation',
    'Handicraft',
    'Gardening',
    'Cleaning',
    'Cooking',
    'Other',
  ];

  static const Map<String, String> categoryIcons = {
    'Farming': '🌾',
    'Construction': '🧱',
    'Fishing': '🎣',
    'Domestic Work': '🏠',
    'Transportation': '🚗',
    'Handicraft': '✂️',
    'Gardening': '🌱',
    'Cleaning': '🧹',
    'Cooking': '👨‍🍳',
    'Other': '💼',
  };
}
