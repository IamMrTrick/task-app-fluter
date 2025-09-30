import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';

class VoiceInputButton extends StatefulWidget {
  final Function(String) onTranscribed;

  const VoiceInputButton({
    super.key,
    required this.onTranscribed,
  });

  @override
  State<VoiceInputButton> createState() => _VoiceInputButtonState();
}

class _VoiceInputButtonState extends State<VoiceInputButton>
    with SingleTickerProviderStateMixin {
  FlutterSoundRecorder? _recorder;
  bool _isRecording = false;
  bool _isProcessing = false;
  bool _isInitialized = false;
  late AnimationController _animationController;
  String? _recordingPath;

  @override
  void initState() {
    super.initState();
    _recorder = FlutterSoundRecorder();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
    _initRecorder();
  }

  Future<void> _initRecorder() async {
    try {
      await _recorder!.openRecorder();
      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      debugPrint('Error initializing recorder: $e');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _recorder?.closeRecorder();
    _recorder = null;
    super.dispose();
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      await _stopRecording();
    } else {
      await _startRecording();
    }
  }

  Future<void> _startRecording() async {
    if (!_isInitialized || _recorder == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recorder not initialized')),
        );
      }
      return;
    }

    try {
      // Request microphone permission
      final status = await Permission.microphone.request();
      if (status != PermissionStatus.granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Microphone permission denied. Please enable in settings.'),
              duration: Duration(seconds: 3),
            ),
          );
        }
        return;
      }

      // Get temporary directory and create file path
      final directory = await getTemporaryDirectory();
      _recordingPath = '${directory.path}/audio_recording_${DateTime.now().millisecondsSinceEpoch}.aac';

      // Start recording
      await _recorder!.startRecorder(
        toFile: _recordingPath,
        codec: Codec.aacADTS,
      );

      setState(() {
        _isRecording = true;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start recording: $e')),
        );
      }
    }
  }

  Future<void> _stopRecording() async {
    if (_recorder == null) return;

    try {
      await _recorder!.stopRecorder();

      setState(() {
        _isRecording = false;
        _isProcessing = true;
      });

      if (_recordingPath != null && mounted) {
        final taskProvider = context.read<TaskProvider>();
        final text = await taskProvider.transcribeAudio(_recordingPath!);

        if (text != null && mounted) {
          widget.onTranscribed(text);
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to transcribe audio')),
          );
        }
      }

      setState(() {
        _isProcessing = false;
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isProcessing) {
      return FloatingActionButton(
        onPressed: null,
        backgroundColor: Colors.grey,
        child: const CircularProgressIndicator(
          color: Colors.white,
          strokeWidth: 2,
        ),
      );
    }

    if (!_isInitialized) {
      return FloatingActionButton(
        onPressed: null,
        backgroundColor: Colors.grey[400],
        child: const Icon(Icons.mic_off, color: Colors.white),
      );
    }

    return FloatingActionButton(
      onPressed: _toggleRecording,
      backgroundColor: _isRecording ? Colors.red : AppTheme.secondaryColor,
      child: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return Icon(
            _isRecording ? Icons.stop : Icons.mic,
            color: Colors.white,
            size: _isRecording
                ? 24 + (4 * _animationController.value)
                : 24,
          );
        },
      ),
    );
  }
}