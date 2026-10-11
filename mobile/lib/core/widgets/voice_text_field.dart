import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../theme/app_colors.dart';

/// A TextField with a mic button that dictates speech into it.
///
/// Phase 12: wraps `speech_to_text` (already in pubspec.yaml, unused
/// before this). Requires RECORD_AUDIO (Android) / NSMicrophoneUsageDescription
/// + NSSpeechRecognitionUsageDescription (iOS) — see AndroidManifest.xml /
/// Info.plist. `initialize()` itself triggers the OS permission prompt the
/// first time it's called; if the person denies it, `_speechAvailable`
/// stays false and the mic button shows an explanatory SnackBar instead
/// of silently doing nothing.
class VoiceTextField extends StatefulWidget {
  final TextEditingController controller;
  final String? hintText;
  final int maxLines;
  final bool alignLabelWithHint;

  const VoiceTextField({
    super.key,
    required this.controller,
    this.hintText,
    this.maxLines = 5,
    this.alignLabelWithHint = true,
  });

  @override
  State<VoiceTextField> createState() => _VoiceTextFieldState();
}

class _VoiceTextFieldState extends State<VoiceTextField> {
  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _speechInitialized = false;
  bool _isListening = false;
  String _textBeforeListening = '';

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    // initialize() only needs to run once per app session — speech_to_text
    // ignores later calls — but it's cheap to call it idempotently here
    // rather than track that separately.
    if (!_speechInitialized) {
      _speechInitialized = await _speech.initialize(
        onStatus: (status) {
          if ((status == 'done' || status == 'notListening') && mounted) {
            setState(() => _isListening = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => _isListening = false);
        },
      );
    }

    if (!_speechInitialized) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Voice input isn't available — check microphone permission for this app in Settings.",
          ),
        ),
      );
      return;
    }

    _textBeforeListening = widget.controller.text;
    setState(() => _isListening = true);

    await _speech.listen(
      onResult: (result) {
        final needsSpace = _textBeforeListening.isNotEmpty && !_textBeforeListening.endsWith(' ');
        final separator = needsSpace ? ' ' : '';
        final newText = '$_textBeforeListening$separator${result.recognizedWords}';
        widget.controller.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length),
        );
      },
    );
  }

  @override
  void dispose() {
    // Don't await in dispose — fire-and-forget is the right call here,
    // the widget is going away regardless.
    if (_isListening) _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      maxLines: widget.maxLines,
      decoration: InputDecoration(
        hintText: widget.hintText,
        alignLabelWithHint: widget.alignLabelWithHint,
        suffixIcon: IconButton(
          icon: Icon(
            _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
            color: _isListening ? AppColors.error : AppColors.lightTextMuted,
          ),
          tooltip: _isListening ? 'Stop listening' : 'Speak instead of typing',
          onPressed: _toggleListening,
        ),
      ),
    );
  }
}
