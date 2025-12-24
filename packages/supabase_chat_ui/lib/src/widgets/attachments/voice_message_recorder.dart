import 'dart:async';
import 'package:flutter/material.dart';
import '../../theme/chat_theme.dart';

/// Voice message recorder widget.
///
/// Shows recording UI with timer, cancel, and send actions.
/// Note: Actual audio recording requires external package integration.
class ChatVoiceMessageRecorder extends StatefulWidget {
  /// Callback when recording should start.
  final VoidCallback? onStartRecording;

  /// Callback when recording should stop and send.
  /// Receives the recording duration.
  final void Function(Duration duration)? onSendRecording;

  /// Callback when recording is cancelled.
  final VoidCallback? onCancelRecording;

  /// Whether recording is currently active.
  final bool isRecording;

  const ChatVoiceMessageRecorder({
    super.key,
    this.onStartRecording,
    this.onSendRecording,
    this.onCancelRecording,
    this.isRecording = false,
  });

  @override
  State<ChatVoiceMessageRecorder> createState() => _ChatVoiceMessageRecorderState();
}

class _ChatVoiceMessageRecorderState extends State<ChatVoiceMessageRecorder>
    with SingleTickerProviderStateMixin {
  Duration _recordingDuration = Duration.zero;
  Timer? _timer;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(ChatVoiceMessageRecorder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRecording && !oldWidget.isRecording) {
      _startTimer();
    } else if (!widget.isRecording && oldWidget.isRecording) {
      _stopTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _recordingDuration = Duration.zero;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _recordingDuration += const Duration(seconds: 1);
      });
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _recordingDuration = Duration.zero;
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);

    if (!widget.isRecording) {
      // Microphone button to start recording
      return IconButton(
        onPressed: widget.onStartRecording,
        icon: const Icon(Icons.mic),
        color: theme.colors.primary,
        tooltip: 'Record voice message',
      );
    }

    // Recording UI
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          // Cancel button
          IconButton(
            onPressed: widget.onCancelRecording,
            icon: const Icon(Icons.close),
            color: theme.colors.error,
            iconSize: 20,
          ),

          // Recording indicator
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: theme.colors.error.withValues(alpha: 0.5 + _pulseController.value * 0.5),
                  shape: BoxShape.circle,
                ),
              );
            },
          ),
          const SizedBox(width: 12),

          // Duration
          Text(
            _formatDuration(_recordingDuration),
            style: theme.textStyles.messageText.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: [const FontFeature.tabularFigures()],
            ),
          ),

          // Waveform animation (visual feedback)
          const SizedBox(width: 16),
          Expanded(
            child: SizedBox(
              height: 32,
              child: _RecordingWaveform(controller: _pulseController, theme: theme),
            ),
          ),
          const SizedBox(width: 16),

          // Send button
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: theme.colors.primary,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: () => widget.onSendRecording?.call(_recordingDuration),
              icon: const Icon(Icons.send),
              color: Colors.white,
              iconSize: 18,
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated waveform during recording.
class _RecordingWaveform extends StatelessWidget {
  final AnimationController controller;
  final ChatTheme theme;

  const _RecordingWaveform({
    required this.controller,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _RecordingWaveformPainter(
            animation: controller.value,
            color: theme.colors.primary,
          ),
        );
      },
    );
  }
}

/// Painter for recording waveform animation.
class _RecordingWaveformPainter extends CustomPainter {
  final double animation;
  final Color color;

  _RecordingWaveformPainter({
    required this.animation,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final barCount = 20;
    final barWidth = size.width / barCount;
    final paint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeWidth = barWidth * 0.5
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < barCount; i++) {
      final wave = ((i / barCount + animation) % 1.0);
      final barHeight = size.height * (0.3 + wave * 0.7);
      final x = i * barWidth + barWidth / 2;
      final y = (size.height - barHeight) / 2;

      canvas.drawLine(
        Offset(x, y),
        Offset(x, y + barHeight),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RecordingWaveformPainter oldDelegate) {
    return oldDelegate.animation != animation;
  }
}
