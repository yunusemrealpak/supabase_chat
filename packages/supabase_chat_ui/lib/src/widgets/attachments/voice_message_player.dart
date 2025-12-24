import 'package:flutter/material.dart';
import '../../theme/chat_theme.dart';

/// Voice message player widget.
///
/// Displays waveform visualization, play/pause button, and duration.
/// Note: Actual audio playback requires external audio package integration.
class ChatVoiceMessagePlayer extends StatefulWidget {
  /// Voice message URL.
  final String audioUrl;

  /// Duration of the voice message.
  final Duration duration;

  /// Whether this is the current user's message.
  final bool isOwnMessage;

  /// Callback when play/pause is tapped.
  /// Apps should implement actual audio playback logic.
  final VoidCallback? onPlayPause;

  /// Current playback state.
  final bool isPlaying;

  /// Current playback position.
  final Duration? currentPosition;

  /// Waveform data (amplitudes 0.0-1.0).
  /// If null, shows generic waveform.
  final List<double>? waveformData;

  const ChatVoiceMessagePlayer({
    super.key,
    required this.audioUrl,
    required this.duration,
    this.isOwnMessage = false,
    this.onPlayPause,
    this.isPlaying = false,
    this.currentPosition,
    this.waveformData,
  });

  @override
  State<ChatVoiceMessagePlayer> createState() => _ChatVoiceMessagePlayerState();
}

class _ChatVoiceMessagePlayerState extends State<ChatVoiceMessagePlayer> {
  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final progress = widget.currentPosition != null && widget.duration.inMilliseconds > 0
        ? widget.currentPosition!.inMilliseconds / widget.duration.inMilliseconds
        : 0.0;

    final displayDuration = widget.currentPosition ?? widget.duration;
    final waveformColor = widget.isOwnMessage
        ? Colors.white.withValues(alpha: 0.8)
        : theme.messageTheme.voiceWaveformColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: theme.messageTheme.voiceMessageRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Play/Pause button
          GestureDetector(
            onTap: widget.onPlayPause,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: widget.isOwnMessage
                    ? Colors.white.withValues(alpha: 0.2)
                    : theme.messageTheme.voicePlayButtonColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                widget.isPlaying ? Icons.pause : Icons.play_arrow,
                color: widget.isOwnMessage
                    ? Colors.white
                    : theme.messageTheme.voicePlayButtonColor,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Waveform
          Expanded(
            child: SizedBox(
              height: 32,
              child: _VoiceWaveform(
                waveformData: widget.waveformData ?? _generateDefaultWaveform(),
                progress: progress,
                color: waveformColor,
                progressColor: widget.isOwnMessage
                    ? Colors.white
                    : theme.messageTheme.voicePlayButtonColor,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Duration
          Text(
            _formatDuration(displayDuration),
            style: widget.isOwnMessage
                ? theme.textStyles.messageTextOwn.copyWith(fontSize: 12)
                : theme.textStyles.messageTimestamp,
          ),
        ],
      ),
    );
  }

  List<double> _generateDefaultWaveform() {
    // Generate generic waveform pattern
    return List.generate(40, (index) {
      final wave = (index % 8) / 8;
      return 0.3 + (wave * 0.7);
    });
  }
}

/// Waveform visualization widget.
class _VoiceWaveform extends StatelessWidget {
  final List<double> waveformData;
  final double progress;
  final Color color;
  final Color progressColor;

  const _VoiceWaveform({
    required this.waveformData,
    required this.progress,
    required this.color,
    required this.progressColor,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _WaveformPainter(
        waveformData: waveformData,
        progress: progress,
        color: color,
        progressColor: progressColor,
      ),
    );
  }
}

/// Custom painter for waveform bars.
class _WaveformPainter extends CustomPainter {
  final List<double> waveformData;
  final double progress;
  final Color color;
  final Color progressColor;

  _WaveformPainter({
    required this.waveformData,
    required this.progress,
    required this.color,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (waveformData.isEmpty) return;

    final barWidth = size.width / waveformData.length;
    final progressX = size.width * progress;

    for (int i = 0; i < waveformData.length; i++) {
      final x = i * barWidth;
      final barHeight = size.height * waveformData[i];
      final y = (size.height - barHeight) / 2;

      final paint = Paint()
        ..color = x < progressX ? progressColor : color
        ..strokeWidth = barWidth * 0.6
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(x + barWidth / 2, y),
        Offset(x + barWidth / 2, y + barHeight),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.waveformData != waveformData;
  }
}
