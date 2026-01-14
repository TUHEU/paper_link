import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path_helper;
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geocoding/geocoding.dart';
import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdfx/pdfx.dart';
import 'package:flutter/services.dart';
import 'package:photo_view/photo_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize database
  await DatabaseHelper.instance.database;

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarBrightness: Brightness.dark,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const PaperLinkApp());
}

class PaperLinkApp extends StatelessWidget {
  const PaperLinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Paper Link',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          systemOverlayStyle: SystemUiOverlayStyle.light,
          elevation: 0,
          backgroundColor: Color(0xFF1a237e),
        ),
      ),
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(),
    );
  }
}

// 🔥 SPLASH SCREEN
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.8, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.3, 1.0, curve: Curves.elasticOut),
      ),
    );

    _animationController.forward();

    // Navigate to WelcomePage after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const RoleSelectionScreen(),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1a237e),
      body: Center(
        child: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Opacity(
              opacity: _fadeAnimation.value,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.school,
                        size: 80,
                        color: Color(0xFF1a237e),
                      ),
                    ),
                    const SizedBox(height: 30),
                    Text(
                      'Paper Link',
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            blurRadius: 10,
                            color: Colors.black.withOpacity(0.3),
                            offset: const Offset(2, 2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Educational Portal & Attendance System',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 40),
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: CircularProgressIndicator(
                        value: _animationController.value,
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.white.withOpacity(0.8),
                        ),
                        backgroundColor: Colors.white.withOpacity(0.2),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Loading...',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// Database Helper Class (Updated with PaperLink features)
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('paperlink.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = path_helper.join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Users table with GPS and messaging settings
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        email TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        firstName TEXT NOT NULL,
        lastName TEXT NOT NULL,
        role TEXT NOT NULL,
        profileImage BLOB,
        createdAt TEXT NOT NULL,
        gpsEnabled INTEGER DEFAULT 0,
        messagingEnabled INTEGER DEFAULT 0,
        locationPermission INTEGER DEFAULT 0,
        cameraPermission INTEGER DEFAULT 0
      )
    ''');

    // Attendance table
    await db.execute('''
      CREATE TABLE attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        studentId TEXT NOT NULL,
        studentName TEXT NOT NULL,
        studentEmail TEXT NOT NULL,
        classroomId TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        timestamp TEXT NOT NULL,
        verifiedByGPS INTEGER NOT NULL,
        photoPath TEXT,
        FOREIGN KEY (studentId) REFERENCES users (id)
      )
    ''');

    // Classrooms table
    await db.execute('''
      CREATE TABLE classrooms (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        radius REAL NOT NULL
      )
    ''');

    // Papers table (PaperLink feature)
    await db.execute('''
      CREATE TABLE papers (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        studentId TEXT NOT NULL,
        studentName TEXT NOT NULL,
        subject TEXT NOT NULL,
        date TEXT NOT NULL,
        fileSize TEXT,
        status TEXT NOT NULL,
        fileType TEXT,
        fileExtension TEXT,
        abstract TEXT,
        uploadedBy TEXT,
        isPublic INTEGER DEFAULT 0,
        hasFile INTEGER DEFAULT 0,
        grade TEXT,
        feedback TEXT,
        rejectionReason TEXT,
        reviewedDate TEXT
      )
    ''');

    // Messages table (PaperLink feature)
    await db.execute('''
      CREATE TABLE messages (
        id TEXT PRIMARY KEY,
        senderId TEXT NOT NULL,
        senderName TEXT NOT NULL,
        receiverId TEXT NOT NULL,
        text TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        isRead INTEGER DEFAULT 0
      )
    ''');

    // Insert default classrooms
    await db.insert('classrooms', {
      'id': 'room_101',
      'name': 'Classroom 101',
      'latitude': 4.0511,
      'longitude': 9.7679,
      'radius': 50.0,
    });

    await db.insert('classrooms', {
      'id': 'room_102',
      'name': 'Classroom 102',
      'latitude': 4.0512,
      'longitude': 9.7678,
      'radius': 50.0,
    });

    await db.insert('classrooms', {
      'id': 'lab_201',
      'name': 'Computer Lab 201',
      'latitude': 4.0513,
      'longitude': 9.7677,
      'radius': 50.0,
    });

    // Insert admin user (PaperLink admin credentials) with all permissions enabled
    await db.insert('users', {
      'id': 'admin001',
      'email': 'admin@paperlink.edu',
      'password': 'Fahdil@1',
      'firstName': 'Fahdil',
      'lastName': 'Admin',
      'role': 'admin',
      'createdAt': DateTime.now().toString(),
      'gpsEnabled': 1,
      'messagingEnabled': 1,
      'locationPermission': 1,
      'cameraPermission': 1,
    });

    // Insert sample users with GPS and messaging enabled for students
    await db.insert('users', {
      'id': 'student001',
      'email': 'john@paperlink.edu',
      'password': 'john123',
      'firstName': 'John',
      'lastName': 'Doe',
      'role': 'student',
      'createdAt': DateTime.now().toString(),
      'gpsEnabled': 1,
      'messagingEnabled': 1,
      'locationPermission': 1,
      'cameraPermission': 1,
    });

    await db.insert('users', {
      'id': 'teacher001',
      'email': 'jane@paperlink.edu',
      'password': 'jane123',
      'firstName': 'Jane',
      'lastName': 'Smith',
      'role': 'teacher',
      'createdAt': DateTime.now().toString(),
      'gpsEnabled': 0,
      'messagingEnabled': 1,
      'locationPermission': 0,
      'cameraPermission': 0,
    });

    // Insert sample papers
    await db.insert('papers', {
      'id': '1',
      'title': 'Introduction to Machine Learning',
      'studentId': 'student001',
      'studentName': 'John Doe',
      'subject': 'Computer Science',
      'date': '2024-01-15',
      'fileSize': '12MB',
      'status': 'pending',
      'fileType': 'PDF',
      'fileExtension': '.pdf',
      'abstract':
          'This paper explores the fundamentals of machine learning algorithms.',
      'uploadedBy': 'student',
      'isPublic': 0,
      'hasFile': 1,
    });

    await db.insert('papers', {
      'id': '2',
      'title': 'Quantum Physics Research',
      'studentId': 'student001',
      'studentName': 'John Doe',
      'subject': 'Physics',
      'date': '2024-01-10',
      'fileSize': '8MB',
      'status': 'approved',
      'fileType': 'PDF',
      'fileExtension': '.pdf',
      'abstract': 'Research on quantum mechanics principles.',
      'uploadedBy': 'student',
      'isPublic': 1,
      'hasFile': 1,
      'grade': 'A',
      'feedback': 'Excellent research work',
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add new columns for GPS and messaging settings
      await db.execute(
        'ALTER TABLE users ADD COLUMN gpsEnabled INTEGER DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE users ADD COLUMN messagingEnabled INTEGER DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE users ADD COLUMN locationPermission INTEGER DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE users ADD COLUMN cameraPermission INTEGER DEFAULT 0',
      );

      // Update existing users based on role
      await db.execute(
        'UPDATE users SET gpsEnabled = 1, messagingEnabled = 1 WHERE role = "admin"',
      );
      await db.execute(
        'UPDATE users SET gpsEnabled = 1, messagingEnabled = 1 WHERE role = "student"',
      );
      await db.execute(
        'UPDATE users SET gpsEnabled = 0, messagingEnabled = 1 WHERE role = "teacher"',
      );
    }
  }

  // User methods
  Future<int> insertUser(Map<String, dynamic> user) async {
    final db = await instance.database;
    return await db.insert('users', user);
  }

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final db = await instance.database;
    return await db.query('users', orderBy: 'createdAt DESC');
  }

  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final db = await instance.database;
    final results = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<Map<String, dynamic>?> getUserById(String id) async {
    final db = await instance.database;
    final results = await db.query('users', where: 'id = ?', whereArgs: [id]);
    return results.isNotEmpty ? results.first : null;
  }

  Future<int> deleteUser(String userId) async {
    final db = await instance.database;
    return await db.delete(
      'users',
      where: 'id = ? AND role != ?',
      whereArgs: [userId, 'admin'],
    );
  }

  Future<int> updateUser(Map<String, dynamic> user) async {
    final db = await instance.database;
    return await db.update(
      'users',
      user,
      where: 'id = ?',
      whereArgs: [user['id']],
    );
  }

  Future<int> updateUserPermissions(
    String userId, {
    bool? gpsEnabled,
    bool? messagingEnabled,
    bool? locationPermission,
    bool? cameraPermission,
  }) async {
    final db = await instance.database;
    final updates = <String, dynamic>{};

    if (gpsEnabled != null) updates['gpsEnabled'] = gpsEnabled ? 1 : 0;
    if (messagingEnabled != null)
      updates['messagingEnabled'] = messagingEnabled ? 1 : 0;
    if (locationPermission != null)
      updates['locationPermission'] = locationPermission ? 1 : 0;
    if (cameraPermission != null)
      updates['cameraPermission'] = cameraPermission ? 1 : 0;

    if (updates.isEmpty) return 0;

    return await db.update(
      'users',
      updates,
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  // Attendance methods
  Future<int> insertAttendance(Map<String, dynamic> attendance) async {
    final db = await instance.database;
    return await db.insert('attendance', attendance);
  }

  Future<List<Map<String, dynamic>>> getAllAttendance() async {
    final db = await instance.database;
    return await db.query('attendance', orderBy: 'timestamp DESC');
  }

  Future<List<Map<String, dynamic>>> getStudentAttendance(
    String studentId,
  ) async {
    final db = await instance.database;
    return await db.query(
      'attendance',
      where: 'studentId = ?',
      whereArgs: [studentId],
      orderBy: 'timestamp DESC',
    );
  }

  // Classroom methods
  Future<List<Map<String, dynamic>>> getAllClassrooms() async {
    final db = await instance.database;
    return await db.query('classrooms');
  }

  Future<int> insertClassroom(Map<String, dynamic> classroom) async {
    final db = await instance.database;
    return await db.insert('classrooms', classroom);
  }

  Future<int> updateUserProfileImage(
    String userId,
    Uint8List? imageBytes,
  ) async {
    final db = await instance.database;
    return await db.update(
      'users',
      {'profileImage': imageBytes},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  Future<Uint8List?> getUserProfileImage(String userId) async {
    final db = await instance.database;
    final results = await db.query(
      'users',
      columns: ['profileImage'],
      where: 'id = ?',
      whereArgs: [userId],
    );
    return results.isNotEmpty
        ? results.first['profileImage'] as Uint8List?
        : null;
  }

  // Paper methods (PaperLink features)
  Future<int> insertPaper(Map<String, dynamic> paper) async {
    final db = await instance.database;
    return await db.insert('papers', paper);
  }

  Future<List<Map<String, dynamic>>> getAllPapers() async {
    final db = await instance.database;
    return await db.query('papers', orderBy: 'date DESC');
  }

  Future<List<Map<String, dynamic>>> getPendingPapers() async {
    final db = await instance.database;
    return await db.query(
      'papers',
      where: 'status = ?',
      whereArgs: ['pending'],
      orderBy: 'date DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getApprovedPapers() async {
    final db = await instance.database;
    return await db.query(
      'papers',
      where: 'status = ?',
      whereArgs: ['approved'],
      orderBy: 'date DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getPublicPapers() async {
    final db = await instance.database;
    return await db.query(
      'papers',
      where: 'isPublic = ?',
      whereArgs: [1],
      orderBy: 'date DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getUserPapers(String userId) async {
    final db = await instance.database;
    return await db.query(
      'papers',
      where: 'studentId = ?',
      whereArgs: [userId],
      orderBy: 'date DESC',
    );
  }

  Future<int> updatePaper(Map<String, dynamic> paper) async {
    final db = await instance.database;
    return await db.update(
      'papers',
      paper,
      where: 'id = ?',
      whereArgs: [paper['id']],
    );
  }

  Future<int> deletePaper(String paperId) async {
    final db = await instance.database;
    return await db.delete('papers', where: 'id = ?', whereArgs: [paperId]);
  }

  // Message methods (PaperLink features)
  Future<int> insertMessage(Map<String, dynamic> message) async {
    final db = await instance.database;
    return await db.insert('messages', message);
  }

  Future<List<Map<String, dynamic>>> getMessagesBetween(
    String user1Id,
    String user2Id,
  ) async {
    final db = await instance.database;
    return await db.rawQuery(
      '''
      SELECT * FROM messages 
      WHERE (senderId = ? AND receiverId = ?) 
         OR (senderId = ? AND receiverId = ?)
      ORDER BY timestamp DESC
    ''',
      [user1Id, user2Id, user2Id, user1Id],
    );
  }

  Future<List<Map<String, dynamic>>> getConversations(String userId) async {
    final db = await instance.database;
    final conversations = await db.rawQuery(
      '''
      SELECT DISTINCT 
        CASE 
          WHEN senderId = ? THEN receiverId 
          ELSE senderId 
        END as otherUserId,
        CASE 
          WHEN senderId = ? THEN (SELECT firstName || ' ' || lastName FROM users WHERE id = receiverId)
          ELSE (SELECT firstName || ' ' || lastName FROM users WHERE id = senderId)
        END as otherUserName,
        MAX(timestamp) as lastTimestamp
      FROM messages 
      WHERE senderId = ? OR receiverId = ?
      GROUP BY otherUserId
      ORDER BY lastTimestamp DESC
    ''',
      [userId, userId, userId, userId],
    );
    return conversations;
  }

  Future<int> markMessagesAsRead(String userId, String otherUserId) async {
    final db = await instance.database;
    return await db.update(
      'messages',
      {'isRead': 1},
      where: 'senderId = ? AND receiverId = ? AND isRead = ?',
      whereArgs: [otherUserId, userId, 0],
    );
  }

  Future<int> getUnreadMessageCount(String userId) async {
    final db = await instance.database;
    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) as count FROM messages 
      WHERE receiverId = ? AND isRead = ?
    ''',
      [userId, 0],
    );
    return result.first['count'] as int;
  }
}

// Location Service Class
class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  Future<bool> checkLocationPermission() async {
    final status = await Permission.location.status;
    if (status.isGranted) {
      return true;
    } else {
      final result = await Permission.location.request();
      return result.isGranted;
    }
  }

  Future<Position> getCurrentLocation() async {
    final hasPermission = await checkLocationPermission();
    if (!hasPermission) {
      throw Exception('Location permission denied');
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  Future<bool> isInClassroom(String classroomId, Position userPosition) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final results = await db.query(
        'classrooms',
        where: 'id = ?',
        whereArgs: [classroomId],
      );

      if (results.isEmpty) return false;

      final classroom = results.first;
      final distance = Geolocator.distanceBetween(
        userPosition.latitude,
        userPosition.longitude,
        classroom['latitude'] as double,
        classroom['longitude'] as double,
      );

      return distance <= (classroom['radius'] as double);
    } catch (e) {
      print('Location error: $e');
      return false;
    }
  }

  Future<String> getAddressFromCoordinates(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        return '${place.street}, ${place.locality}, ${place.country}';
      }
      return 'Unknown location';
    } catch (e) {
      return 'Location unavailable';
    }
  }

  Stream<Position> getLocationStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    );
  }
}

// Camera Service Class
class CameraService {
  static final CameraService _instance = CameraService._internal();
  factory CameraService() => _instance;
  CameraService._internal();

  final ImagePicker _imagePicker = ImagePicker();
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;

  Future<void> initializeCamera() async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      _cameras = await availableCameras();
      if (_cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras![0],
          ResolutionPreset.medium,
        );
        await _cameraController!.initialize();
      }
    } catch (e) {
      print('Camera initialization error: $e');
    }
  }

  Future<File?> takePhoto() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      return photo != null ? File(photo.path) : null;
    } catch (e) {
      print('Error taking photo: $e');
      return null;
    }
  }

  Future<File?> pickPhotoFromGallery() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      return photo != null ? File(photo.path) : null;
    } catch (e) {
      print('Error picking photo: $e');
      return null;
    }
  }

  Future<Uint8List?> compressAndConvertPhoto(File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      return Uint8List.fromList(bytes);
    } catch (e) {
      print('Error processing photo: $e');
      return null;
    }
  }

  void dispose() {
    _cameraController?.dispose();
    _cameraController = null;
  }

  CameraController? get cameraController => _cameraController;
  bool get isCameraInitialized =>
      _cameraController?.value.isInitialized ?? false;
}

// File Storage Manager for Papers (PaperLink feature)
class FileStorageManager {
  static final FileStorageManager _instance = FileStorageManager._internal();

  factory FileStorageManager() {
    return _instance;
  }

  FileStorageManager._internal();

  final Map<String, File> _fileStorage = {};
  final Map<String, String> _filePaths = {};
  final Map<String, String> _fileTypes = {};

  void storeFile(String paperId, File file, String fileType) {
    _fileStorage[paperId] = file;
    _filePaths[paperId] = file.path;
    _fileTypes[paperId] = fileType;
  }

  File? getFile(String paperId) {
    return _fileStorage[paperId];
  }

  String? getFilePath(String paperId) {
    return _filePaths[paperId];
  }

  String? getFileType(String paperId) {
    return _fileTypes[paperId];
  }

  bool isImageFile(String paperId) {
    final fileType = _fileTypes[paperId] ?? '';
    final path = _filePaths[paperId] ?? '';
    return fileType.toLowerCase().contains('image') ||
        path.toLowerCase().endsWith('.jpg') ||
        path.toLowerCase().endsWith('.jpeg') ||
        path.toLowerCase().endsWith('.png') ||
        path.toLowerCase().endsWith('.gif') ||
        path.toLowerCase().endsWith('.bmp') ||
        path.toLowerCase().endsWith('.webp');
  }

  bool isPdfFile(String paperId) {
    final fileType = _fileTypes[paperId] ?? '';
    final path = _filePaths[paperId] ?? '';
    return fileType.toLowerCase().contains('pdf') ||
        path.toLowerCase().endsWith('.pdf');
  }

  void removeFile(String paperId) {
    _fileStorage.remove(paperId);
    _filePaths.remove(paperId);
    _fileTypes.remove(paperId);
  }

  bool hasFile(String paperId) {
    return _fileStorage.containsKey(paperId);
  }
}

// Paper Data Manager (PaperLink feature)
class PaperDataManager {
  static final PaperDataManager _instance = PaperDataManager._internal();

  factory PaperDataManager() {
    return _instance;
  }

  PaperDataManager._internal();

  final FileStorageManager fileStorage = FileStorageManager();
  final DatabaseHelper dbHelper = DatabaseHelper.instance;

  Future<void> addPaper(
    Map<String, dynamic> paper, {
    File? file,
    String? fileType,
  }) async {
    await dbHelper.insertPaper(paper);
    if (file != null && fileType != null) {
      fileStorage.storeFile(paper['id'], file, fileType);
    }
  }

  Future<void> updatePaperStatus(
    String paperId,
    String status, {
    String? grade,
    String? feedback,
  }) async {
    final paper = await _getPaperById(paperId);
    if (paper != null) {
      paper['status'] = status;
      if (grade != null) paper['grade'] = grade;
      if (feedback != null) paper['feedback'] = feedback;
      if (status == 'approved') paper['isPublic'] = 1;
      await dbHelper.updatePaper(paper);
    }
  }

  Future<Map<String, dynamic>?> _getPaperById(String paperId) async {
    final papers = await dbHelper.getAllPapers();
    return papers.firstWhere(
      (paper) => paper['id'] == paperId,
      orElse: () => {},
    );
  }

  Future<void> removePaper(String paperId) async {
    await dbHelper.deletePaper(paperId);
    fileStorage.removeFile(paperId);
  }

  Future<File?> getPaperFile(String paperId) async {
    return fileStorage.getFile(paperId);
  }

  Future<List<Map<String, dynamic>>> getPendingPapers() async {
    return await dbHelper.getPendingPapers();
  }

  Future<List<Map<String, dynamic>>> getApprovedPapers() async {
    return await dbHelper.getApprovedPapers();
  }

  Future<List<Map<String, dynamic>>> getPublicPapers() async {
    return await dbHelper.getPublicPapers();
  }

  Future<List<Map<String, dynamic>>> getUserPapers(String userId) async {
    return await dbHelper.getUserPapers(userId);
  }
}

// Role Selection Screen
class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1a237e),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF283593), Color(0xFF1a237e)],
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.school,
                        size: 40,
                        color: Color(0xFF1a237e),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Paper Link',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.5,
                        shadows: [
                          Shadow(
                            blurRadius: 5,
                            color: Colors.black38,
                            offset: Offset(2, 2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Educational Portal & Attendance System',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Select Your Role',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Please choose your role to continue',
                      style: TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                    const SizedBox(height: 30),

                    _buildRoleCard(
                      icon: Icons.person,
                      title: 'Student Portal',
                      subtitle: 'Submit papers & mark attendance',
                      color: const Color(0xFF4CAF50),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const LoginScreen(role: 'student'),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 15),

                    _buildRoleCard(
                      icon: Icons.school,
                      title: 'Teacher Portal',
                      subtitle: 'Manage attendance & view papers',
                      color: const Color(0xFF2196F3),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const LoginScreen(role: 'teacher'),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 15),

                    _buildRoleCard(
                      icon: Icons.admin_panel_settings,
                      title: 'Admin Portal',
                      subtitle: 'System administration',
                      color: const Color(0xFFF44336),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const LoginScreen(role: 'admin'),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 30),

                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                        ),
                      ),
                      child: const Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.gps_fixed,
                                color: Colors.white70,
                                size: 16,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'GPS + Camera Attendance Tracking',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Paper submission & management system',
                            style: TextStyle(
                              color: Colors.white30,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white.withOpacity(0.2)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.white.withOpacity(0.7),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// Login Screen
class LoginScreen extends StatefulWidget {
  final String role;

  const LoginScreen({super.key, required this.role});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  final LocationService _locationService = LocationService();
  bool _isAdminLogin = false;
  bool _locationEnabled = false;
  bool _cameraEnabled = false;
  bool _isPasswordVisible = false;

  @override
  void initState() {
    super.initState();
    _isAdminLogin = widget.role == 'admin';
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    if (widget.role != 'admin') {
      // Check user's permission settings from database
      final user = await DatabaseHelper.instance.getUserByEmail(
        _emailController.text.trim(),
      );
      if (user != null) {
        final hasLocationPermission = user['locationPermission'] == 1;
        final hasCameraPermission = user['cameraPermission'] == 1;

        setState(() {
          _locationEnabled = hasLocationPermission;
          _cameraEnabled = hasCameraPermission;
        });
      } else {
        final hasLocationPermission = await _locationService
            .checkLocationPermission();
        final cameraStatus = await Permission.camera.status;
        final hasCameraPermission = cameraStatus.isGranted;

        setState(() {
          _locationEnabled = hasLocationPermission;
          _cameraEnabled = hasCameraPermission;
        });
      }
    }
  }

  Future<void> _requestCameraPermission() async {
    final status = await Permission.camera.request();
    setState(() {
      _cameraEnabled = status.isGranted;
    });

    // Update user's camera permission in database
    final user = await DatabaseHelper.instance.getUserByEmail(
      _emailController.text.trim(),
    );
    if (user != null) {
      await DatabaseHelper.instance.updateUserPermissions(
        user['id'],
        cameraPermission: status.isGranted,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1a237e),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF283593), Color(0xFF1a237e)],
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Spacer(),
                        Text(
                          '${widget.role[0].toUpperCase()}${widget.role.substring(1)} Login',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Icon(
                      widget.role == 'student'
                          ? Icons.person
                          : widget.role == 'teacher'
                          ? Icons.school
                          : Icons.admin_panel_settings,
                      size: 80,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _isAdminLogin
                          ? 'System Administration'
                          : widget.role == 'teacher'
                          ? 'Teacher Portal'
                          : 'Student Portal',
                      style: const TextStyle(
                        fontSize: 20,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (widget.role != 'admin')
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildPermissionIndicator('GPS', _locationEnabled),
                          const SizedBox(width: 10),
                          _buildPermissionIndicator('Camera', _cameraEnabled),
                        ],
                      ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(30),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: TextFormField(
                          controller: _emailController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: 'Email Address',
                            labelStyle: const TextStyle(color: Colors.white70),
                            hintText: 'username@paperlink.edu',
                            hintStyle: const TextStyle(color: Colors.white54),
                            prefixIcon: const Icon(
                              Icons.email,
                              color: Colors.white70,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(20),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your email';
                            }
                            return null;
                          },
                          onChanged: (value) async {
                            // Check permissions when email changes
                            if (value.contains('@')) {
                              await _checkPermissions();
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 20),

                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: TextFormField(
                          controller: _passwordController,
                          style: const TextStyle(color: Colors.white),
                          obscureText: !_isPasswordVisible,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            labelStyle: const TextStyle(color: Colors.white70),
                            prefixIcon: const Icon(
                              Icons.lock,
                              color: Colors.white70,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _isPasswordVisible
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                color: Colors.white70,
                              ),
                              onPressed: () {
                                setState(() {
                                  _isPasswordVisible = !_isPasswordVisible;
                                });
                              },
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(20),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your password';
                            }
                            return null;
                          },
                        ),
                      ),

                      const SizedBox(height: 20),

                      if (!_locationEnabled && widget.role != 'admin')
                        Container(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final hasPermission = await _locationService
                                  .checkLocationPermission();
                              setState(() {
                                _locationEnabled = hasPermission;
                              });

                              // Update user's location permission in database
                              final user = await DatabaseHelper.instance
                                  .getUserByEmail(_emailController.text.trim());
                              if (user != null) {
                                await DatabaseHelper.instance
                                    .updateUserPermissions(
                                      user['id'],
                                      locationPermission: hasPermission,
                                    );
                              }

                              if (!hasPermission) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: Color(0xFF283593),
                                    content: Text(
                                      'Location permission required for attendance',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2196F3),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            icon: const Icon(Icons.gps_fixed),
                            label: const Text('ENABLE LOCATION'),
                          ),
                        ),

                      if (!_cameraEnabled && widget.role != 'admin')
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 10),
                          child: ElevatedButton.icon(
                            onPressed: _requestCameraPermission,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF9C27B0),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('ENABLE CAMERA'),
                          ),
                        ),

                      if ((!_locationEnabled || !_cameraEnabled) &&
                          widget.role != 'admin')
                        const SizedBox(height: 20),

                      if (_errorMessage != null)
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.red.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error,
                                color: Colors.red,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ),

                      if (_errorMessage != null) const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _loginUser,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isAdminLogin
                                ? const Color(0xFFF44336)
                                : widget.role == 'teacher'
                                ? const Color(0xFF2196F3)
                                : const Color(0xFF4CAF50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Text(
                                  _isAdminLogin ? 'ADMIN LOGIN' : 'LOGIN',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),

                      if (!_isAdminLogin) ...[
                        const SizedBox(height: 20),
                        TextButton(
                          onPressed: _showForgotPasswordDialog,
                          child: const Text(
                            'Forgot Password?',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 30),

                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.gps_fixed,
                                  color: Colors.white54,
                                  size: 16,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'GPS + Camera Attendance Tracking',
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Paper submission & management system',
                              style: TextStyle(
                                color: Colors.white30,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionIndicator(String label, bool enabled) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: enabled
            ? Colors.green.withOpacity(0.2)
            : Colors.red.withOpacity(0.2),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: enabled ? Colors.green : Colors.red),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            enabled ? Icons.check : Icons.close,
            color: enabled ? Colors.green : Colors.red,
            size: 14,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: enabled ? Colors.green : Colors.red,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loginUser() async {
    if (!_formKey.currentState!.validate()) return;

    if (widget.role != 'admin' && (!_locationEnabled || !_cameraEnabled)) {
      setState(() {
        _errorMessage = 'Please enable all required permissions';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await Future.delayed(const Duration(milliseconds: 500));

      final email = _emailController.text.trim();
      final password = _passwordController.text;

      // Special admin login
      if (widget.role == 'admin' &&
          email == 'Fahdil' &&
          password == 'Fahdil@1') {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          'currentUser',
          json.encode({
            'id': 'admin001',
            'email': 'admin@paperlink.edu',
            'firstName': 'Fahdil',
            'lastName': 'Admin',
            'role': 'admin',
            'gpsEnabled': 1,
            'messagingEnabled': 1,
          }),
        );

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => const DashboardScreen(role: 'admin'),
          ),
          (route) => false,
        );
        return;
      }

      final user = await DatabaseHelper.instance.getUserByEmail(email);

      if (user == null || user['password'] != password) {
        setState(() {
          _errorMessage = 'Invalid email or password';
          _isLoading = false;
        });
        return;
      }

      if (user['role'] != widget.role) {
        setState(() {
          _errorMessage = 'Access denied. This account is not a ${widget.role}';
          _isLoading = false;
        });
        return;
      }

      // Check if user has GPS and messaging enabled
      final gpsEnabled = user['gpsEnabled'] == 1;
      final messagingEnabled = user['messagingEnabled'] == 1;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'currentUser',
        json.encode({
          ...user,
          'gpsEnabled': gpsEnabled,
          'messagingEnabled': messagingEnabled,
        }),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => DashboardScreen(role: widget.role),
        ),
        (route) => false,
      );
    } catch (e) {
      setState(() {
        _errorMessage = 'Login failed: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  void _showForgotPasswordDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF283593),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Reset Password',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Please contact your system administrator to reset your password.\n\n'
          'Send an email to: admin@paperlink.edu',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK', style: TextStyle(color: Color(0xFF4CAF50))),
          ),
        ],
      ),
    );
  }
}

// Dashboard Screen - Combined features
class DashboardScreen extends StatefulWidget {
  final String role;

  const DashboardScreen({super.key, required this.role});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _currentUser;
  Position? _currentLocation;
  String _currentAddress = 'Getting location...';
  bool _isTracking = false;
  Uint8List? _profileImage;
  int _unreadMessages = 0;
  int _pendingPapers = 0;

  final LocationService _locationService = LocationService();
  final CameraService _cameraService = CameraService();
  final PaperDataManager _paperManager = PaperDataManager();
  StreamSubscription<Position>? _locationSubscription;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
    _getCurrentLocation();
    _loadProfileImage();
    _loadUnreadMessages();
    _loadPendingPapers();
    _cameraService.initializeCamera();
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    _cameraService.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString('currentUser');
    if (userJson != null) {
      setState(() {
        _currentUser = Map<String, dynamic>.from(json.decode(userJson));
      });
    }
  }

  Future<void> _loadProfileImage() async {
    if (_currentUser != null) {
      try {
        final image = await DatabaseHelper.instance.getUserProfileImage(
          _currentUser!['id'],
        );
        setState(() {
          _profileImage = image;
        });
      } catch (e) {
        print('Error loading profile image: $e');
      }
    }
  }

  Future<void> _loadUnreadMessages() async {
    if (_currentUser != null) {
      final count = await DatabaseHelper.instance.getUnreadMessageCount(
        _currentUser!['id'],
      );
      setState(() {
        _unreadMessages = count;
      });
    }
  }

  Future<void> _loadPendingPapers() async {
    if (widget.role == 'admin') {
      final papers = await _paperManager.getPendingPapers();
      setState(() {
        _pendingPapers = papers.length;
      });
    }
  }

  Future<void> _updateProfileImage() async {
    final File? photo = await _cameraService.takePhoto();
    if (photo != null && _currentUser != null) {
      final compressedImage = await _cameraService.compressAndConvertPhoto(
        photo,
      );
      if (compressedImage != null) {
        await DatabaseHelper.instance.updateUserProfileImage(
          _currentUser!['id'],
          compressedImage,
        );
        setState(() {
          _profileImage = compressedImage;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF4CAF50),
            content: Text('Profile photo updated successfully!'),
          ),
        );
      }
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      final position = await _locationService.getCurrentLocation();
      final address = await _locationService.getAddressFromCoordinates(
        position.latitude,
        position.longitude,
      );

      setState(() {
        _currentLocation = position;
        _currentAddress = address;
      });
    } catch (e) {
      setState(() {
        _currentAddress = 'Unable to get location: $e';
      });
    }
  }

  void _startLocationTracking() {
    _locationSubscription = _locationService.getLocationStream().listen(
      (position) {
        setState(() {
          _currentLocation = position;
        });
      },
      onError: (error) {
        print('Location tracking error: $error');
      },
    );

    setState(() {
      _isTracking = true;
    });
  }

  void _stopLocationTracking() {
    _locationSubscription?.cancel();
    setState(() {
      _isTracking = false;
    });
  }

  Future<void> _markAttendanceWithPhoto(String classroomId) async {
    if (_currentUser == null || _currentLocation == null) return;

    try {
      final isInClassroom = await _locationService.isInClassroom(
        classroomId,
        _currentLocation!,
      );
      if (!isInClassroom) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFFF44336),
            content: Text('You are not in the classroom area'),
          ),
        );
        return;
      }

      final File? photo = await _cameraService.takePhoto();
      if (photo == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFFF44336),
            content: Text('Please take a photo to mark attendance'),
          ),
        );
        return;
      }

      await DatabaseHelper.instance.insertAttendance({
        'studentId': _currentUser!['id'],
        'studentName':
            '${_currentUser!['firstName']} ${_currentUser!['lastName']}',
        'studentEmail': _currentUser!['email'],
        'classroomId': classroomId,
        'latitude': _currentLocation!.latitude,
        'longitude': _currentLocation!.longitude,
        'timestamp': DateTime.now().toString(),
        'verifiedByGPS': isInClassroom ? 1 : 0,
        'photoPath': photo.path,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF4CAF50),
          content: Text('Attendance marked successfully with photo!'),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFF44336),
          content: Text('Error: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final gpsEnabled = _currentUser?['gpsEnabled'] == 1;
    final messagingEnabled = _currentUser?['messagingEnabled'] == 1;

    return Scaffold(
      backgroundColor: const Color(0xFF1a237e),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF283593), Color(0xFF1a237e)],
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.logout, color: Colors.white),
                          onPressed: () async {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.remove('currentUser');
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const RoleSelectionScreen(),
                              ),
                              (route) => false,
                            );
                          },
                        ),
                        const Spacer(),
                        Text(
                          '${widget.role[0].toUpperCase()}${widget.role.substring(1)} Dashboard',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const Spacer(),
                        Stack(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chat, color: Colors.white),
                              onPressed: messagingEnabled
                                  ? _openMessages
                                  : null,
                              tooltip: 'Messages',
                            ),
                            if (_unreadMessages > 0 && messagingEnabled)
                              Positioned(
                                right: 8,
                                top: 8,
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 16,
                                    minHeight: 16,
                                  ),
                                  child: Text(
                                    _unreadMessages.toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            if (!messagingEnabled)
                              Positioned(
                                right: 8,
                                top: 8,
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Colors.grey,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 16,
                                    minHeight: 16,
                                  ),
                                  child: const Icon(
                                    Icons.block,
                                    color: Colors.white,
                                    size: 10,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                          ),
                          onPressed: _updateProfileImage,
                          tooltip: 'Update profile photo',
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Profile Image
                    GestureDetector(
                      onTap: _updateProfileImage,
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: widget.role == 'admin'
                            ? const Color(0xFFF44336)
                            : widget.role == 'teacher'
                            ? const Color(0xFF2196F3)
                            : const Color(0xFF4CAF50),
                        backgroundImage: _profileImage != null
                            ? MemoryImage(_profileImage!)
                            : null,
                        child: _profileImage == null
                            ? Icon(
                                widget.role == 'admin'
                                    ? Icons.admin_panel_settings
                                    : widget.role == 'teacher'
                                    ? Icons.school
                                    : Icons.person,
                                size: 40,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),

                    const SizedBox(height: 15),
                    Text(
                      'Welcome, ${_currentUser?['firstName'] ?? 'User'}!',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _currentUser?['email'] ?? '',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 15),

                    // User Status Indicators
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (gpsEnabled)
                          Container(
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: Colors.green),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.gps_fixed,
                                  size: 14,
                                  color: Colors.green,
                                ),
                                const SizedBox(width: 5),
                                const Text(
                                  'GPS',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (messagingEnabled)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: Colors.blue),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.chat,
                                  size: 14,
                                  color: Colors.blue,
                                ),
                                const SizedBox(width: 5),
                                const Text(
                                  'Messages',
                                  style: TextStyle(
                                    color: Colors.blue,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 15),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: widget.role == 'admin'
                            ? const Color(0xFFF44336).withOpacity(0.2)
                            : widget.role == 'teacher'
                            ? const Color(0xFF2196F3).withOpacity(0.2)
                            : const Color(0xFF4CAF50).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: widget.role == 'admin'
                              ? const Color(0xFFF44336)
                              : widget.role == 'teacher'
                              ? const Color(0xFF2196F3)
                              : const Color(0xFF4CAF50),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        widget.role.toUpperCase(),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: widget.role == 'admin'
                              ? const Color(0xFFF44336)
                              : widget.role == 'teacher'
                              ? const Color(0xFF2196F3)
                              : const Color(0xFF4CAF50),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (widget.role != 'admin' && gpsEnabled)
                Container(
                  margin: const EdgeInsets.all(20),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.white.withOpacity(0.2)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.gps_fixed,
                            color: _currentLocation != null
                                ? const Color(0xFF4CAF50)
                                : const Color(0xFFF44336),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _currentLocation != null
                                      ? 'Location Active'
                                      : 'Location Inactive',
                                  style: TextStyle(
                                    color: _currentLocation != null
                                        ? const Color(0xFF4CAF50)
                                        : const Color(0xFFF44336),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  _currentAddress,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              _isTracking ? Icons.stop : Icons.play_arrow,
                              color: _isTracking
                                  ? const Color(0xFFF44336)
                                  : const Color(0xFF4CAF50),
                            ),
                            onPressed: () {
                              if (_isTracking) {
                                _stopLocationTracking();
                              } else {
                                _startLocationTracking();
                              }
                            },
                            tooltip: _isTracking
                                ? 'Stop Tracking'
                                : 'Start Tracking',
                          ),
                        ],
                      ),
                      if (_currentLocation != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildLocationInfo(
                              'Lat',
                              _currentLocation!.latitude.toStringAsFixed(6),
                            ),
                            _buildLocationInfo(
                              'Lng',
                              _currentLocation!.longitude.toStringAsFixed(6),
                            ),
                            _buildLocationInfo(
                              'Accuracy',
                              '${_currentLocation!.accuracy.toStringAsFixed(2)}m',
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

              if (widget.role != 'admin' && !gpsEnabled)
                Container(
                  margin: const EdgeInsets.all(20),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.gps_off, color: Colors.red),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'GPS Disabled',
                              style: TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Contact admin to enable GPS tracking',
                              style: TextStyle(
                                color: Colors.red.withOpacity(0.8),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick Actions',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Select an option below',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.7),
                      ),
                    ),
                    const SizedBox(height: 25),

                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 15,
                      mainAxisSpacing: 15,
                      childAspectRatio: 1.2,
                      children: _getDashboardActions(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLocationInfo(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  List<Widget> _getDashboardActions() {
    final gpsEnabled = _currentUser?['gpsEnabled'] == 1;
    final messagingEnabled = _currentUser?['messagingEnabled'] == 1;

    if (widget.role == 'admin') {
      return [
        _buildDashboardCard(
          icon: Icons.people,
          title: 'Manage Users',
          subtitle: 'View all users',
          color: const Color(0xFFF44336),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const UserManagementScreen(),
            ),
          ),
        ),
        _buildDashboardCard(
          icon: Icons.person_add,
          title: 'Add User',
          subtitle: 'Create new user',
          color: const Color(0xFF4CAF50),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const RegisterUserScreen()),
          ),
        ),
        _buildDashboardCard(
          icon: Icons.pending_actions,
          title: 'Pending Papers',
          subtitle: 'Review submissions',
          color: const Color(0xFFFF9800),
          count: _pendingPapers,
          onTap: () => _showPendingPapersScreen(),
        ),
        _buildDashboardCard(
          icon: Icons.library_books,
          title: 'Papers',
          subtitle: 'View all papers',
          color: const Color(0xFF2196F3),
          onTap: () => _showPapersManagement(),
        ),
        _buildDashboardCard(
          icon: Icons.upload,
          title: 'Upload',
          subtitle: 'Share resources',
          color: const Color(0xFF4CAF50),
          onTap: () => _showUploadPaperDialog(),
        ),
        _buildDashboardCard(
          icon: Icons.analytics,
          title: 'Analytics',
          subtitle: 'View statistics',
          color: const Color(0xFF9C27B0),
          onTap: _showAnalytics,
        ),
      ];
    } else if (widget.role == 'teacher') {
      return [
        _buildDashboardCard(
          icon: Icons.list_alt,
          title: 'Attendance',
          subtitle: 'View records',
          color: const Color(0xFF4CAF50),
          onTap: () => _showAttendanceRecords(),
        ),
        _buildDashboardCard(
          icon: Icons.library_books,
          title: 'Papers',
          subtitle: 'View submissions',
          color: const Color(0xFF2196F3),
          onTap: () => _showPublicPapers(),
        ),
        _buildDashboardCard(
          icon: Icons.class_,
          title: 'Classrooms',
          subtitle: 'View locations',
          color: const Color(0xFF9C27B0),
          onTap: () => _showClassroomsDialog(),
        ),
        _buildDashboardCard(
          icon: Icons.location_on,
          title: 'Location',
          subtitle: 'View GPS data',
          color: gpsEnabled ? const Color(0xFFF44336) : Colors.grey,
          onTap: gpsEnabled ? _showLocationDetails : null,
        ),
        _buildDashboardCard(
          icon: Icons.photo_camera,
          title: 'Camera',
          subtitle: 'Take photo',
          color: const Color(0xFFFF9800),
          onTap: _updateProfileImage,
        ),
        _buildDashboardCard(
          icon: Icons.chat,
          title: 'Messages',
          subtitle: 'Communicate',
          color: messagingEnabled ? const Color(0xFF00BCD4) : Colors.grey,
          count: messagingEnabled ? _unreadMessages : 0,
          onTap: messagingEnabled ? _openMessages : null,
        ),
      ];
    } else {
      return [
        _buildDashboardCard(
          icon: Icons.camera_alt,
          title: 'Mark Attendance',
          subtitle: 'Take photo to mark',
          color: gpsEnabled ? const Color(0xFF4CAF50) : Colors.grey,
          onTap: gpsEnabled ? _showClassroomSelection : null,
        ),
        _buildDashboardCard(
          icon: Icons.upload_file,
          title: 'Submit Paper',
          subtitle: 'Upload document',
          color: const Color(0xFF2196F3),
          onTap: () => _showStudentUploadDialog(),
        ),
        _buildDashboardCard(
          icon: Icons.library_books,
          title: 'My Papers',
          subtitle: 'View submissions',
          color: const Color(0xFF9C27B0),
          onTap: () => _showMyPapers(),
        ),
        _buildDashboardCard(
          icon: Icons.assignment,
          title: 'Attendance',
          subtitle: 'My records',
          color: const Color(0xFFFF9800),
          onTap: _showMyAttendance,
        ),
        _buildDashboardCard(
          icon: Icons.public,
          title: 'Public Papers',
          subtitle: 'Browse resources',
          color: const Color(0xFF00BCD4),
          onTap: () => _showPublicPapers(),
        ),
        _buildDashboardCard(
          icon: Icons.chat,
          title: 'Messages',
          subtitle: 'Communicate',
          color: messagingEnabled ? const Color(0xFFF44336) : Colors.grey,
          count: messagingEnabled ? _unreadMessages : 0,
          onTap: messagingEnabled ? _openMessages : null,
        ),
      ];
    }
  }

  Widget _buildDashboardCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    int? count,
    required VoidCallback? onTap,
  }) {
    final isDisabled = onTap == null;

    return InkWell(
      onTap: isDisabled ? null : onTap,
      borderRadius: BorderRadius.circular(15),
      child: Opacity(
        opacity: isDisabled ? 0.5 : 1.0,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white.withOpacity(0.2)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 30),
                  ),
                  const SizedBox(height: 15),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.7),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (isDisabled)
                    const Padding(
                      padding: EdgeInsets.only(top: 5),
                      child: Icon(Icons.lock, size: 16, color: Colors.grey),
                    ),
                ],
              ),
              if (count != null && count > 0)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      count.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // Navigation methods for different features
  void _openMessages() async {
    if (_currentUser == null) return;

    final conversations = await DatabaseHelper.instance.getConversations(
      _currentUser!['id'],
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF283593),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Messages', style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: conversations.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.chat, size: 60, color: Colors.white70),
                      SizedBox(height: 10),
                      Text(
                        'No messages yet',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: conversations.length,
                  itemBuilder: (context, index) {
                    final conv = conversations[index];
                    return ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFF4CAF50),
                        child: Icon(Icons.person, color: Colors.white),
                      ),
                      title: Text(
                        conv['otherUserName'],
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        'Last activity',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward,
                        color: Colors.white70,
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _openChat(conv['otherUserId'], conv['otherUserName']);
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CLOSE',
              style: TextStyle(color: Color(0xFF4CAF50)),
            ),
          ),
        ],
      ),
    );
  }

  void _openChat(String otherUserId, String otherUserName) async {
    if (_currentUser == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          currentUserId: _currentUser!['id'],
          currentUserName:
              '${_currentUser!['firstName']} ${_currentUser!['lastName']}',
          otherUserId: otherUserId,
          otherUserName: otherUserName,
        ),
      ),
    );
  }

  void _showStudentUploadDialog() {
    showDialog(
      context: context,
      builder: (context) => UploadPaperDialog(
        userId: _currentUser!['id'],
        userName: '${_currentUser!['firstName']} ${_currentUser!['lastName']}',
        isAdmin: false,
      ),
    );
  }

  void _showUploadPaperDialog() {
    showDialog(
      context: context,
      builder: (context) => UploadPaperDialog(
        userId: _currentUser!['id'],
        userName: '${_currentUser!['firstName']} ${_currentUser!['lastName']}',
        isAdmin: true,
      ),
    );
  }

  void _showPendingPapersScreen() async {
    final papers = await _paperManager.getPendingPapers();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF283593),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Pending Papers',
          style: TextStyle(color: Colors.white),
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: papers.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check, size: 60, color: Colors.white70),
                      SizedBox(height: 10),
                      Text(
                        'No pending papers',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: papers.length,
                  itemBuilder: (context, index) {
                    final paper = papers[index];
                    return ListTile(
                      leading: const Icon(
                        Icons.description,
                        color: Color(0xFF4CAF50),
                      ),
                      title: Text(
                        paper['title'],
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        'By: ${paper['studentName']}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.check, color: Colors.green),
                            onPressed: () => _acceptPaper(paper['id']),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: () => _rejectPaper(paper['id']),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CLOSE',
              style: TextStyle(color: Color(0xFF4CAF50)),
            ),
          ),
        ],
      ),
    );
  }

  void _acceptPaper(String paperId) async {
    // Implement paper acceptance logic
    await _paperManager.updatePaperStatus(
      paperId,
      'approved',
      grade: 'A',
      feedback: 'Good work!',
    );
    setState(() {
      _pendingPapers--;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Color(0xFF4CAF50),
        content: Text('Paper accepted successfully!'),
      ),
    );
  }

  void _rejectPaper(String paperId) async {
    // Implement paper rejection logic
    await _paperManager.updatePaperStatus(paperId, 'rejected');
    setState(() {
      _pendingPapers--;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Color(0xFFF44336),
        content: Text('Paper rejected'),
      ),
    );
  }

  void _showPapersManagement() async {
    final papers = await DatabaseHelper.instance.getAllPapers();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF283593),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('All Papers', style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: papers.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.description, size: 60, color: Colors.white70),
                      SizedBox(height: 10),
                      Text(
                        'No papers available',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: papers.length,
                  itemBuilder: (context, index) {
                    final paper = papers[index];
                    return ListTile(
                      leading: Icon(
                        paper['status'] == 'approved'
                            ? Icons.check_circle
                            : Icons.pending,
                        color: paper['status'] == 'approved'
                            ? Colors.green
                            : Colors.orange,
                      ),
                      title: Text(
                        paper['title'],
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        '${paper['studentName']} - ${paper['status']}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CLOSE',
              style: TextStyle(color: Color(0xFF4CAF50)),
            ),
          ),
        ],
      ),
    );
  }

  void _showPublicPapers() async {
    final papers = await _paperManager.getPublicPapers();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF283593),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Public Papers',
          style: TextStyle(color: Colors.white),
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: papers.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.public, size: 60, color: Colors.white70),
                      SizedBox(height: 10),
                      Text(
                        'No public papers available',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: papers.length,
                  itemBuilder: (context, index) {
                    final paper = papers[index];
                    return ListTile(
                      leading: const Icon(
                        Icons.description,
                        color: Color(0xFF4CAF50),
                      ),
                      title: Text(
                        paper['title'],
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        'By: ${paper['studentName']} - Grade: ${paper['grade'] ?? 'N/A'}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CLOSE',
              style: TextStyle(color: Color(0xFF4CAF50)),
            ),
          ),
        ],
      ),
    );
  }

  void _showMyPapers() async {
    if (_currentUser == null) return;
    final papers = await _paperManager.getUserPapers(_currentUser!['id']);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF283593),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('My Papers', style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: papers.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.description, size: 60, color: Colors.white70),
                      SizedBox(height: 10),
                      Text(
                        'You have no papers yet',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: papers.length,
                  itemBuilder: (context, index) {
                    final paper = papers[index];
                    return ListTile(
                      leading: Icon(
                        paper['status'] == 'approved'
                            ? Icons.check_circle
                            : Icons.pending,
                        color: paper['status'] == 'approved'
                            ? Colors.green
                            : Colors.orange,
                      ),
                      title: Text(
                        paper['title'],
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        '${paper['subject']} - ${paper['status']}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CLOSE',
              style: TextStyle(color: Color(0xFF4CAF50)),
            ),
          ),
        ],
      ),
    );
  }

  void _showClassroomSelection() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF283593),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Select Classroom',
          style: TextStyle(color: Colors.white),
        ),
        content: FutureBuilder<List<Map<String, dynamic>>>(
          future: DatabaseHelper.instance.getAllClassrooms(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Center(
                child: Text(
                  'No classrooms found',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            return SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final classroom = snapshot.data![index];
                  return ListTile(
                    leading: const Icon(Icons.class_, color: Color(0xFF4CAF50)),
                    title: Text(
                      classroom['name'],
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: Text(
                      '${classroom['latitude']}, ${classroom['longitude']}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward,
                      color: Colors.white70,
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _markAttendanceWithPhoto(classroom['id']);
                    },
                  );
                },
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CANCEL',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }

  void _showLocationDetails() {
    if (_currentLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFF44336),
          content: Text('Unable to get location'),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF283593),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Location Details',
          style: TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLocationDetailRow(
                'Latitude',
                _currentLocation!.latitude.toStringAsFixed(6),
              ),
              _buildLocationDetailRow(
                'Longitude',
                _currentLocation!.longitude.toStringAsFixed(6),
              ),
              _buildLocationDetailRow(
                'Accuracy',
                '${_currentLocation!.accuracy.toStringAsFixed(2)} meters',
              ),
              const SizedBox(height: 15),
              const Text(
                'Address:',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              Text(
                _currentAddress,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CLOSE',
              style: TextStyle(color: Color(0xFF4CAF50)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(color: Colors.white70),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMyAttendance() async {
    if (_currentUser == null) return;

    final attendance = await DatabaseHelper.instance.getStudentAttendance(
      _currentUser!['id'],
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF283593),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'My Attendance',
          style: TextStyle(color: Colors.white),
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: attendance.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 60,
                        color: Colors.white70,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No attendance records found',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: attendance.length,
                  itemBuilder: (context, index) {
                    final record = attendance[index];
                    final date = DateTime.parse(record['timestamp']);

                    return Card(
                      color: Colors.white.withOpacity(0.1),
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: Icon(
                          record['verifiedByGPS'] == 1
                              ? Icons.check_circle
                              : Icons.error,
                          color: record['verifiedByGPS'] == 1
                              ? const Color(0xFF4CAF50)
                              : const Color(0xFFF44336),
                        ),
                        title: Text(
                          record['classroomId'],
                          style: const TextStyle(color: Colors.white),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Date: ${date.toString().split(' ')[0]}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              'Time: ${date.toString().split(' ')[1].split('.')[0]}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              'GPS Verified: ${record['verifiedByGPS'] == 1 ? 'Yes' : 'No'}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CLOSE',
              style: TextStyle(color: Color(0xFF4CAF50)),
            ),
          ),
        ],
      ),
    );
  }

  void _showAttendanceRecords() async {
    final attendance = await DatabaseHelper.instance.getAllAttendance();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF283593),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Attendance Records',
          style: TextStyle(color: Colors.white),
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: attendance.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 60,
                        color: Colors.white70,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No attendance records found',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: attendance.length,
                  itemBuilder: (context, index) {
                    final record = attendance[index];
                    final date = DateTime.parse(record['timestamp']);

                    return Card(
                      color: Colors.white.withOpacity(0.1),
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(
                          Icons.person,
                          color: Color(0xFF4CAF50),
                        ),
                        title: Text(
                          record['studentName'],
                          style: const TextStyle(color: Colors.white),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Class: ${record['classroomId']}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              'Date: ${date.toString().split(' ')[0]} ${date.toString().split(' ')[1].split('.')[0]}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              'GPS: ${record['verifiedByGPS'] == 1 ? 'Verified' : 'Not Verified'}',
                              style: TextStyle(
                                color: record['verifiedByGPS'] == 1
                                    ? const Color(0xFF4CAF50)
                                    : const Color(0xFFF44336),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CLOSE',
              style: TextStyle(color: Color(0xFF4CAF50)),
            ),
          ),
        ],
      ),
    );
  }

  void _showClassroomsDialog() async {
    final classrooms = await DatabaseHelper.instance.getAllClassrooms();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF283593),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Classrooms', style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: double.maxFinite,
          child: classrooms.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.class_, size: 60, color: Colors.white70),
                      SizedBox(height: 10),
                      Text(
                        'No classrooms found',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: classrooms.length,
                  itemBuilder: (context, index) {
                    final classroom = classrooms[index];
                    return Card(
                      color: Colors.white.withOpacity(0.1),
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(
                          Icons.class_,
                          color: Color(0xFF4CAF50),
                        ),
                        title: Text(
                          classroom['name'],
                          style: const TextStyle(color: Colors.white),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Coordinates: ${classroom['latitude']}, ${classroom['longitude']}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              'Radius: ${classroom['radius']} meters',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CLOSE',
              style: TextStyle(color: Color(0xFF4CAF50)),
            ),
          ),
        ],
      ),
    );
  }

  void _showAnalytics() async {
    final users = await DatabaseHelper.instance.getAllUsers();
    final attendance = await DatabaseHelper.instance.getAllAttendance();
    final papers = await DatabaseHelper.instance.getAllPapers();
    final classrooms = await DatabaseHelper.instance.getAllClassrooms();

    final gpsEnabledUsers = users
        .where((user) => user['gpsEnabled'] == 1)
        .length;

    final messagingEnabledUsers = users
        .where((user) => user['messagingEnabled'] == 1)
        .length;

    final gpsVerified = attendance
        .where((record) => record['verifiedByGPS'] == 1)
        .length;

    final approvedPapers = papers
        .where((paper) => paper['status'] == 'approved')
        .length;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF283593),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'System Analytics',
          style: TextStyle(color: Colors.white),
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildAnalyticsItem('Total Users', users.length.toString()),
                _buildAnalyticsItem(
                  'GPS Enabled Users',
                  gpsEnabledUsers.toString(),
                ),
                _buildAnalyticsItem(
                  'Messaging Enabled Users',
                  messagingEnabledUsers.toString(),
                ),
                _buildAnalyticsItem(
                  'Total Attendance',
                  attendance.length.toString(),
                ),
                _buildAnalyticsItem('Total Papers', papers.length.toString()),
                _buildAnalyticsItem('Classrooms', classrooms.length.toString()),
                _buildAnalyticsItem('GPS Verified', gpsVerified.toString()),
                _buildAnalyticsItem(
                  'Approved Papers',
                  approvedPapers.toString(),
                ),
                _buildAnalyticsItem(
                  'Pending Papers',
                  _pendingPapers.toString(),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'System Status: Active\nDatabase: Connected\nLocation: GPS Enabled\nPaper System: Operational\nMessaging: Enabled',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CLOSE',
              style: TextStyle(color: Color(0xFF4CAF50)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70)),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// Upload Paper Dialog
class UploadPaperDialog extends StatefulWidget {
  final String userId;
  final String userName;
  final bool isAdmin;

  const UploadPaperDialog({
    super.key,
    required this.userId,
    required this.userName,
    required this.isAdmin,
  });

  @override
  State<UploadPaperDialog> createState() => _UploadPaperDialogState();
}

class _UploadPaperDialogState extends State<UploadPaperDialog> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  File? _selectedFile;
  String? _selectedFileType;
  String? _selectedFileExtension;
  String? _selectedSubject = 'Computer Science';
  bool _isLoading = false;

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );

    if (result != null && result.files.single.path != null) {
      setState(() {
        _selectedFile = File(result.files.single.path!);
        _selectedFileExtension = result.files.single.extension;
        _selectedFileType = _getFileTypeFromExtension(_selectedFileExtension);
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? file = await _picker.pickImage(
      source: source,
      imageQuality: 85,
    );

    if (file != null) {
      setState(() {
        _selectedFile = File(file.path);
        _selectedFileExtension = 'jpg';
        _selectedFileType = 'IMAGE';
      });
    }
  }

  String _getFileTypeFromExtension(String? extension) {
    if (extension == null) return 'FILE';
    switch (extension.toLowerCase()) {
      case 'pdf':
        return 'PDF';
      case 'jpg':
      case 'jpeg':
      case 'png':
        return 'IMAGE';
      default:
        return 'FILE';
    }
  }

  Future<void> _uploadPaper() async {
    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a title'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a file'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final paperData = {
        'id': '${widget.userId}_${DateTime.now().millisecondsSinceEpoch}',
        'title': _titleController.text,
        'studentId': widget.userId,
        'studentName': widget.userName,
        'subject': _selectedSubject!,
        'date': DateTime.now().toString().split(' ')[0],
        'fileSize': '${_selectedFile!.lengthSync() ~/ 1024}KB',
        'status': widget.isAdmin ? 'approved' : 'pending',
        'fileType': _selectedFileType ?? 'FILE',
        'fileExtension': _selectedFileExtension != null
            ? '.$_selectedFileExtension'
            : '.file',
        'abstract': _descriptionController.text.isNotEmpty
            ? _descriptionController.text
            : 'Paper submitted by ${widget.isAdmin ? 'admin' : 'student'}',
        'uploadedBy': widget.isAdmin ? 'admin' : 'student',
        'isPublic': widget.isAdmin ? 1 : 0,
        'hasFile': 1,
      };

      if (widget.isAdmin) {
        paperData['grade'] = 'A';
        paperData['feedback'] = 'Uploaded by admin';
      }

      final paperManager = PaperDataManager();
      await paperManager.addPaper(
        paperData,
        file: _selectedFile,
        fileType: _selectedFileType,
      );

      if (!widget.isAdmin) {
        // Send message to admin
        await DatabaseHelper.instance.insertMessage({
          'id': 'MSG${DateTime.now().millisecondsSinceEpoch}',
          'senderId': widget.userId,
          'senderName': widget.userName,
          'receiverId': 'admin001',
          'text':
              'I have submitted a new paper: "${_titleController.text}" for review.',
          'timestamp': DateTime.now().toString(),
          'isRead': 0,
        });
      }

      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isAdmin
                ? 'Paper uploaded and published publicly!'
                : 'Paper submitted for review!',
          ),
          backgroundColor: const Color(0xFF4CAF50),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: const Color(0xFFF44336),
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF283593),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        widget.isAdmin ? 'Upload Paper as Admin' : 'Submit Paper for Review',
        style: const TextStyle(color: Colors.white),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: _selectedSubject,
              items: const [
                DropdownMenuItem(
                  value: 'Computer Science',
                  child: Text('Computer Science'),
                ),
                DropdownMenuItem(
                  value: 'Mathematics',
                  child: Text('Mathematics'),
                ),
                DropdownMenuItem(value: 'Physics', child: Text('Physics')),
                DropdownMenuItem(value: 'Chemistry', child: Text('Chemistry')),
                DropdownMenuItem(value: 'Economics', child: Text('Economics')),
              ],
              onChanged: (value) => setState(() => _selectedSubject = value),
              decoration: const InputDecoration(
                labelText: 'Subject',
                labelStyle: TextStyle(color: Colors.white70),
                border: OutlineInputBorder(),
              ),
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Paper Title',
                labelStyle: TextStyle(color: Colors.white70),
                border: OutlineInputBorder(),
              ),
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description/Abstract',
                labelStyle: TextStyle(color: Colors.white70),
                border: OutlineInputBorder(),
              ),
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 16),
            Container(
              height: 150,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white70),
                borderRadius: BorderRadius.circular(8),
              ),
              child: _selectedFile == null
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.cloud_upload,
                            color: Colors.white70,
                            size: 48,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'No file selected',
                            style: TextStyle(color: Colors.white70),
                          ),
                          Text(
                            'Supports: PDF, JPG, PNG',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: _selectedFileType == 'IMAGE'
                              ? Image.file(_selectedFile!, fit: BoxFit.cover)
                              : const Center(
                                  child: Icon(
                                    Icons.insert_drive_file,
                                    size: 60,
                                    color: Colors.white70,
                                  ),
                                ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            _selectedFile!.path.split('/').last,
                            style: const TextStyle(color: Colors.white70),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: _pickFile,
                  icon: const Icon(Icons.insert_drive_file),
                  label: const Text('Browse'),
                ),
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Camera'),
                ),
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo),
                  label: const Text('Gallery'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('CANCEL', style: TextStyle(color: Colors.white70)),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _uploadPaper,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4CAF50),
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(widget.isAdmin ? 'UPLOAD' : 'SUBMIT'),
        ),
      ],
    );
  }
}

// Chat Screen
class ChatScreen extends StatefulWidget {
  final String currentUserId;
  final String currentUserName;
  final String otherUserId;
  final String otherUserName;

  const ChatScreen({
    super.key,
    required this.currentUserId,
    required this.currentUserName,
    required this.otherUserId,
    required this.otherUserName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _markMessagesAsRead();
  }

  Future<void> _loadMessages() async {
    final messages = await DatabaseHelper.instance.getMessagesBetween(
      widget.currentUserId,
      widget.otherUserId,
    );
    setState(() {
      _messages.addAll(messages);
      _isLoading = false;
    });
  }

  Future<void> _markMessagesAsRead() async {
    await DatabaseHelper.instance.markMessagesAsRead(
      widget.currentUserId,
      widget.otherUserId,
    );
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final newMessage = {
      'id': 'MSG${DateTime.now().millisecondsSinceEpoch}',
      'senderId': widget.currentUserId,
      'senderName': widget.currentUserName,
      'receiverId': widget.otherUserId,
      'text': text,
      'timestamp': DateTime.now().toString(),
      'isRead': 0,
    };

    await DatabaseHelper.instance.insertMessage(newMessage);

    setState(() {
      _messages.insert(0, newMessage);
    });

    _messageController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Message sent!'),
        duration: Duration(seconds: 1),
        backgroundColor: Color(0xFF4CAF50),
      ),
    );
  }

  String _formatTime(String timestamp) {
    final date = DateTime.parse(timestamp);
    return '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1a237e),
      appBar: AppBar(
        backgroundColor: const Color(0xFF283593),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.otherUserName,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const Text(
              'Online',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat, size: 60, color: Colors.white70),
                        SizedBox(height: 10),
                        Text(
                          'No messages yet',
                          style: TextStyle(color: Colors.white70),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Start a conversation!',
                          style: TextStyle(color: Colors.white54),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      final isMe = message['senderId'] == widget.currentUserId;

                      return Align(
                        alignment: isMe
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isMe
                                ? const Color(0xFF4CAF50)
                                : Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                message['text'],
                                style: TextStyle(
                                  color: isMe ? Colors.white : Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatTime(message['timestamp']),
                                style: TextStyle(
                                  color: isMe ? Colors.white70 : Colors.white54,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colors.white.withOpacity(0.2)),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Type your message...',
                      hintStyle: const TextStyle(color: Colors.white54),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.1),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: const Color(0xFF4CAF50),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// User Management Screen
class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final users = await DatabaseHelper.instance.getAllUsers();
      setState(() {
        _users = users;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load users: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleGPS(String userId, bool currentStatus) async {
    await DatabaseHelper.instance.updateUserPermissions(
      userId,
      gpsEnabled: !currentStatus,
    );
    await _loadUsers();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: !currentStatus
            ? const Color(0xFF4CAF50)
            : const Color(0xFFF44336),
        content: Text(!currentStatus ? 'GPS Enabled' : 'GPS Disabled'),
      ),
    );
  }

  Future<void> _toggleMessaging(String userId, bool currentStatus) async {
    await DatabaseHelper.instance.updateUserPermissions(
      userId,
      messagingEnabled: !currentStatus,
    );
    await _loadUsers();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: !currentStatus
            ? const Color(0xFF4CAF50)
            : const Color(0xFFF44336),
        content: Text(
          !currentStatus ? 'Messaging Enabled' : 'Messaging Disabled',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1a237e),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF283593), Color(0xFF1a237e)],
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Spacer(),
                        const Text(
                          'User Management',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.refresh, color: Colors.white),
                          onPressed: _loadUsers,
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.person_add,
                            color: Colors.white,
                          ),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const RegisterUserScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Icon(Icons.people, size: 60, color: Colors.white),
                    const SizedBox(height: 10),
                    const Text(
                      'Manage System Users',
                      style: TextStyle(fontSize: 18, color: Colors.white70),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(20),
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _errorMessage != null
                    ? Center(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _users.length,
                        itemBuilder: (context, index) {
                          final user = _users[index];
                          final gpsEnabled = user['gpsEnabled'] == 1;
                          final messagingEnabled =
                              user['messagingEnabled'] == 1;
                          final isAdmin = user['role'] == 'admin';
                          final isStudent = user['role'] == 'student';

                          return Card(
                            color: Colors.white.withOpacity(0.1),
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: user['role'] == 'admin'
                                    ? const Color(0xFFF44336)
                                    : user['role'] == 'teacher'
                                    ? const Color(0xFF2196F3)
                                    : const Color(0xFF4CAF50),
                                child: Text(
                                  user['firstName'][0],
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                              title: Text(
                                '${user['firstName']} ${user['lastName']}',
                                style: const TextStyle(color: Colors.white),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${user['email']} - ${user['role']}',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Row(
                                    children: [
                                      GestureDetector(
                                        onTap: isAdmin
                                            ? null
                                            : () => _toggleGPS(
                                                user['id'],
                                                gpsEnabled,
                                              ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: gpsEnabled
                                                ? Colors.green.withOpacity(0.2)
                                                : Colors.red.withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: gpsEnabled
                                                  ? Colors.green
                                                  : Colors.red,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.gps_fixed,
                                                size: 12,
                                                color: gpsEnabled
                                                    ? Colors.green
                                                    : Colors.red,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'GPS',
                                                style: TextStyle(
                                                  color: gpsEnabled
                                                      ? Colors.green
                                                      : Colors.red,
                                                  fontSize: 10,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      GestureDetector(
                                        onTap: isAdmin
                                            ? null
                                            : () => _toggleMessaging(
                                                user['id'],
                                                messagingEnabled,
                                              ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: messagingEnabled
                                                ? Colors.blue.withOpacity(0.2)
                                                : Colors.red.withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: messagingEnabled
                                                  ? Colors.blue
                                                  : Colors.red,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.chat,
                                                size: 12,
                                                color: messagingEnabled
                                                    ? Colors.blue
                                                    : Colors.red,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Messages',
                                                style: TextStyle(
                                                  color: messagingEnabled
                                                      ? Colors.blue
                                                      : Colors.red,
                                                  fontSize: 10,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              trailing: user['role'] != 'admin'
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Color(0xFFF44336),
                                      ),
                                      onPressed: () => _deleteUser(user['id']),
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _deleteUser(String userId) async {
    await DatabaseHelper.instance.deleteUser(userId);
    setState(() {
      _users.removeWhere((user) => user['id'] == userId);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Color(0xFF4CAF50),
        content: Text('User deleted successfully'),
      ),
    );
  }
}

// Register User Screen
class RegisterUserScreen extends StatefulWidget {
  const RegisterUserScreen({super.key});

  @override
  State<RegisterUserScreen> createState() => _RegisterUserScreenState();
}

class _RegisterUserScreenState extends State<RegisterUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _selectedRole = 'student';
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  // Default permissions based on role
  bool _enableGPS = true;
  bool _enableMessaging = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1a237e),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF283593), Color(0xFF1a237e)],
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Spacer(),
                        const Text(
                          'Register New User',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Icon(Icons.person_add, size: 80, color: Colors.white),
                    const SizedBox(height: 20),
                    const Text(
                      'Add New User to System',
                      style: TextStyle(fontSize: 20, color: Colors.white70),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(30),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: TextFormField(
                          controller: _firstNameController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: 'First Name',
                            labelStyle: const TextStyle(color: Colors.white70),
                            prefixIcon: const Icon(
                              Icons.person,
                              color: Colors.white70,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(20),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter first name';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 20),

                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: TextFormField(
                          controller: _lastNameController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: 'Last Name',
                            labelStyle: const TextStyle(color: Colors.white70),
                            prefixIcon: const Icon(
                              Icons.person_outline,
                              color: Colors.white70,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(20),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter last name';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 20),

                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: TextFormField(
                          controller: _emailController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: 'Email Address',
                            labelStyle: const TextStyle(color: Colors.white70),
                            hintText: 'username@paperlink.edu',
                            hintStyle: const TextStyle(color: Colors.white54),
                            prefixIcon: const Icon(
                              Icons.email,
                              color: Colors.white70,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(20),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter email';
                            }
                            if (!value.contains('@')) {
                              return 'Please enter valid email';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 20),

                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: TextFormField(
                          controller: _passwordController,
                          style: const TextStyle(color: Colors.white),
                          obscureText: true,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            labelStyle: const TextStyle(color: Colors.white70),
                            prefixIcon: const Icon(
                              Icons.lock,
                              color: Colors.white70,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(20),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter password';
                            }
                            if (value.length < 6) {
                              return 'Password must be at least 6 characters';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 20),

                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: TextFormField(
                          controller: _confirmPasswordController,
                          style: const TextStyle(color: Colors.white),
                          obscureText: true,
                          decoration: InputDecoration(
                            labelText: 'Confirm Password',
                            labelStyle: const TextStyle(color: Colors.white70),
                            prefixIcon: const Icon(
                              Icons.lock_outline,
                              color: Colors.white70,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(20),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please confirm password';
                            }
                            if (value != _passwordController.text) {
                              return 'Passwords do not match';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 20),

                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Select Role',
                              style: TextStyle(color: Colors.white70),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _buildRoleOption(
                                  'Student',
                                  'student',
                                  const Color(0xFF4CAF50),
                                ),
                                const SizedBox(width: 10),
                                _buildRoleOption(
                                  'Teacher',
                                  'teacher',
                                  const Color(0xFF2196F3),
                                ),
                                const SizedBox(width: 10),
                                _buildRoleOption(
                                  'Admin',
                                  'admin',
                                  const Color(0xFFF44336),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Permission Settings
                      if (_selectedRole != 'admin')
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.2),
                            ),
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Enable Features',
                                style: TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 10),

                              // GPS Toggle
                              Row(
                                children: [
                                  Icon(
                                    Icons.gps_fixed,
                                    color: _enableGPS
                                        ? Colors.green
                                        : Colors.grey,
                                  ),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Text(
                                      'GPS Location Tracking',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                  Switch(
                                    value: _enableGPS,
                                    onChanged: _selectedRole == 'student'
                                        ? (value) =>
                                              setState(() => _enableGPS = value)
                                        : null,
                                    activeColor: Colors.green,
                                  ),
                                ],
                              ),
                              if (_selectedRole != 'student')
                                Padding(
                                  padding: const EdgeInsets.only(
                                    left: 34,
                                    top: 4,
                                  ),
                                  child: Text(
                                    'Only students require GPS for attendance',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.6),
                                      fontSize: 12,
                                    ),
                                  ),
                                ),

                              const SizedBox(height: 15),

                              // Messaging Toggle
                              Row(
                                children: [
                                  Icon(
                                    Icons.chat,
                                    color: _enableMessaging
                                        ? Colors.blue
                                        : Colors.grey,
                                  ),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Text(
                                      'Messaging System',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                  Switch(
                                    value: _enableMessaging,
                                    onChanged: (value) => setState(
                                      () => _enableMessaging = value,
                                    ),
                                    activeColor: Colors.blue,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 20),

                      if (_errorMessage != null)
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.red.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error,
                                color: Colors.red,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ),

                      if (_successMessage != null)
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.green.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _successMessage!,
                                  style: const TextStyle(color: Colors.green),
                                ),
                              ),
                            ],
                          ),
                        ),

                      if (_errorMessage != null || _successMessage != null)
                        const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _registerUser,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4CAF50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : const Text(
                                  'REGISTER USER',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),

                      const SizedBox(height: 40),

                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Column(
                          children: [
                            Text(
                              'User Registration Guidelines',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              '• All users must have valid email\n'
                              '• Students get GPS enabled automatically\n'
                              '• Teachers get messaging enabled\n'
                              '• Admins have all features enabled\n'
                              '• Students need GPS for attendance tracking',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleOption(String label, String value, Color color) {
    final isSelected = _selectedRole == value;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedRole = value;
            // Set default permissions based on role
            if (value == 'student') {
              _enableGPS = true;
              _enableMessaging = true;
            } else if (value == 'teacher') {
              _enableGPS = false;
              _enableMessaging = true;
            } else if (value == 'admin') {
              _enableGPS = true;
              _enableMessaging = true;
            }
          });
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.3) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? color : Colors.white.withOpacity(0.2),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                value == 'student'
                    ? Icons.person
                    : value == 'teacher'
                    ? Icons.school
                    : Icons.admin_panel_settings,
                color: isSelected ? color : Colors.white70,
                size: 24,
              ),
              const SizedBox(height: 5),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? color : Colors.white70,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _registerUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final email = _emailController.text.trim();
      final existingUser = await DatabaseHelper.instance.getUserByEmail(email);

      if (existingUser != null) {
        setState(() {
          _errorMessage = 'Email already exists';
          _isLoading = false;
        });
        return;
      }

      // Set permissions based on role
      final gpsEnabled =
          _selectedRole == 'admin' ||
          (_selectedRole == 'student' && _enableGPS);
      final messagingEnabled = _selectedRole == 'admin' || _enableMessaging;

      final newUser = {
        'id': '${_selectedRole}_${DateTime.now().millisecondsSinceEpoch}',
        'email': email,
        'password': _passwordController.text,
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'role': _selectedRole,
        'createdAt': DateTime.now().toString(),
        'gpsEnabled': gpsEnabled ? 1 : 0,
        'messagingEnabled': messagingEnabled ? 1 : 0,
        'locationPermission': 0,
        'cameraPermission': 0,
      };

      await DatabaseHelper.instance.insertUser(newUser);

      setState(() {
        _successMessage =
            'User registered successfully!\n'
            'GPS: ${gpsEnabled ? 'Enabled' : 'Disabled'}\n'
            'Messaging: ${messagingEnabled ? 'Enabled' : 'Disabled'}';
        _isLoading = false;
      });

      // Clear form
      _firstNameController.clear();
      _lastNameController.clear();
      _emailController.clear();
      _passwordController.clear();
      _confirmPasswordController.clear();

      await Future.delayed(const Duration(seconds: 3));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _errorMessage = 'Registration failed: ${e.toString()}';
        _isLoading = false;
      });
    }
  }
}
