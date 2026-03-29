import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';

class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  final stt.SpeechToText _speechToText = stt.SpeechToText();

  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isInitialized = false;

  // Initialize TTS
  Future<void> initializeTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);

    _flutterTts.setCompletionHandler(() {
      _isSpeaking = false;
    });

    _flutterTts.setErrorHandler((msg) {
      _isSpeaking = false;
    });

    _isInitialized = true;
  }

  // Speak text
  Future<void> speak(String text) async {
    if (!_isInitialized) {
      await initializeTts();
    }

    if (text.isNotEmpty) {
      _isSpeaking = true;
      await _flutterTts.speak(text);
    }
  }

  // Stop speaking
  Future<void> stopSpeaking() async {
    await _flutterTts.stop();
    _isSpeaking = false;
  }

  // Check if speaking
  bool get isSpeaking => _isSpeaking;

  // Listen for speech and return result
  Future<String?> listen({
    required Function(String) onResult,
    Function()? onListening,
    Function()? onDone,
    Function(String)? onError,
  }) async {
    // Request microphone permission
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      onError?.call('Microphone permission denied');
      return null;
    }

    bool available = await _speechToText.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          _isListening = false;
          onDone?.call();
        }
      },
      onError: (error) {
        _isListening = false;
        onError?.call(error.errorMsg);
      },
    );

    if (!available) {
      onError?.call('Speech recognition not available');
      return null;
    }

    String? result;

    await _speechToText.listen(
      onResult: (value) {
        if (value.finalResult) {
          result = value.recognizedWords;
          onResult(value.recognizedWords);
          _isListening = false;
        } else {
          _isListening = true;
          onListening?.call();
        }
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
      localeId: "en_US",
    );

    _isListening = true;
    return result;
  }

  // Stop listening
  Future<void> stopListening() async {
    await _speechToText.stop();
    _isListening = false;
  }

  // Check if listening
  bool get isListening => _isListening;

  // Cancel listening
  Future<void> cancelListening() async {
    await _speechToText.cancel();
    _isListening = false;
  }

  // Check if speech recognition is available
  Future<bool> isAvailable() async {
    return await _speechToText.initialize();
  }

  // Dispose resources
  void dispose() {
    _flutterTts.stop();
    _speechToText.cancel();
  }
}
