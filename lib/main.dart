import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

part 'main.g.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appDocumentDir = await getApplicationDocumentsDirectory();
  Hive.init(appDocumentDir.path);
  Hive.registerAdapter(FeedbackDataAdapter());
  await Hive.openBox<FeedbackData>('feedbackQueue');
  runApp(const FeedbackApp());
}

@HiveType(typeId: 0)
class FeedbackData extends HiveObject {
  @HiveField(0)
  final int rating;

  @HiveField(1)
  final bool? thumbsUp;

  @HiveField(2)
  final String comments;

  @HiveField(3)
  final DateTime timestamp;

  FeedbackData({
    required this.rating,
    this.thumbsUp,
    required this.comments,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'rating': rating,
    'thumbsUp': thumbsUp,
    'comments': comments,
    'timestamp': timestamp.toIso8601String(),
  };
}

class FeedbackApp extends StatelessWidget {
  const FeedbackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IoT Feedback',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const FeedbackForm(),
    );
  }
}

class FeedbackForm extends StatefulWidget {
  const FeedbackForm({super.key});

  @override
  State<FeedbackForm> createState() => _FeedbackFormState();
}

class _FeedbackFormState extends State<FeedbackForm> {
  final Dio _dio = Dio();
  final Connectivity _connectivity = Connectivity();
  final Box<FeedbackData> _feedbackBox = Hive.box<FeedbackData>('feedbackQueue');

  int _rating = 0;
  bool? _thumbsUp;
  bool _isSubmitting = false;
  bool _hasConnectivity = true;
  bool _isProcessingQueue = false;
  int _queuedItems = 0;
  final _commentsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initConnectivity();
    _updateQueueCount();
  }

  Future<void> _initConnectivity() async {
    try {
      var result = await _connectivity.checkConnectivity();
      _updateConnectionStatus(result);
    } catch (e) {
        print("Connection Error: $e");
    }
    _connectivity.onConnectivityChanged.listen(_updateConnectionStatus);
  }

  void _updateConnectionStatus(List<ConnectivityResult> results) {
    final hasConnection = results.any((e)=>e != ConnectivityResult.none ) ;
    setState(() => _hasConnectivity = hasConnection);

    if (hasConnection && _feedbackBox.isNotEmpty) {
      _processFeedbackQueue();
    }
  }

  void _updateQueueCount() {
    setState(() => _queuedItems = _feedbackBox.length);
  }

  Future<void> _submitFeedback() async {
    if (_rating == 0 && _thumbsUp == null) {
      _showSnackBar('Please provide feedback');
      return;
    }

    setState(() => _isSubmitting = true);

    final feedback = FeedbackData(
      rating: _rating,
      thumbsUp: _thumbsUp,
      comments: _commentsController.text,
      timestamp: DateTime.now(),
    );

    if (_hasConnectivity) {
      await _sendFeedback(feedback);
    } else {
      await _storeFeedbackLocally(feedback);
    }
if(mounted)FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = false);
  }

  Future<void> _sendFeedback(FeedbackData feedback) async {
    try {
      await _dio.post(
        'https://formbold.com/s/9xvMl',
        data: feedback.toJson(),
        options: Options(
          contentType: Headers.jsonContentType,
          sendTimeout: const Duration(seconds: 10),
        ),
      );
      _resetForm();
      _showSnackBar('Feedback submitted!');
    } catch (e) {
      await _storeFeedbackLocally(feedback);
      _showSnackBar('Failed to send. Stored offline for retry.');
    }
  }

  Future<void> _storeFeedbackLocally(FeedbackData feedback) async {
    await _feedbackBox.add(feedback);
    _updateQueueCount();
    _resetForm();
    _showSnackBar('Feedback saved offline. Will send when online.');
  }

  Future<void> _processFeedbackQueue() async {
    if (_isProcessingQueue) return;
    _isProcessingQueue = true;

    while (_feedbackBox.isNotEmpty && _hasConnectivity) {
      final feedback = _feedbackBox.getAt(0);
      if (feedback == null) break;

      try {
        await _sendFeedback(feedback);
        await _feedbackBox.deleteAt(0);
        _updateQueueCount();
      } catch (e) {
        break;
      }
    }
    _isProcessingQueue = false;
  }

  void _resetForm() {
    setState(() {
      _rating = 0;
      _thumbsUp = null;
      _commentsController.clear();
    });
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('IoT Feedback')),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 20,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Rate your experience:', style: TextStyle(fontSize: 18)),
                Row(
                  children: List.generate(5, (index) {
                    return IconButton(
                      icon: Icon(
                        index < _rating ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 36,
                      ),
                      onPressed: () => setState(() => _rating = index + 1),
                    );
                  }),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Quick feedback:', style: TextStyle(fontSize: 18)),
                Row(
                  spacing: 16,
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.thumb_up,
                        color: _thumbsUp == true ? Colors.green : Colors.grey,
                        size: 36,
                      ),
                      onPressed: () => setState(() => _thumbsUp = true),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.thumb_down,
                        color: _thumbsUp == false ? Colors.red : Colors.grey,
                        size: 36,
                      ),
                      onPressed: () => setState(() => _thumbsUp = false),
                    ),
                  ],
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Additional comments:', style: TextStyle(fontSize: 18)),
                TextField(
                  maxLines: 3,
                  controller: _commentsController,
                  decoration: InputDecoration(
                    hintText: 'Enter your comments...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Icon(
                  _hasConnectivity ? Icons.wifi : Icons.wifi_off,
                  color: _hasConnectivity ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 8),
                Text(
                  _hasConnectivity ? 'Online' : 'Offline',
                  style: TextStyle(
                    color: _hasConnectivity ? Colors.green : Colors.red,
                  ),
                ),
                const Spacer(),
                if (_queuedItems > 0)
                  Row(
                    spacing: 4,
                    children: [
                      const Icon(Icons.hourglass_bottom, color: Colors.orange),
                      Text('$_queuedItems in queue'),
                    ],
                  ),
              ],
            ),
            Center(
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitFeedback,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                ),
                child: _isSubmitting
                    ? const CircularProgressIndicator()
                    : const Text('Submit Feedback', style: TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}