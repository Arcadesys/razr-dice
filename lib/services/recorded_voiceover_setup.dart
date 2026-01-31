import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'recorded_voiceover.dart';

/// Required clip IDs for recorded voiceover: phrases + numbers 1-20, 30..100.
List<String> get requiredVoiceoverClipIds {
  final ids = <String>['you_rolled', 'and', 'total'];
  for (var i = 1; i <= 20; i++) {
    ids.add(i.toString());
  }
  for (var t = 30; t <= 100; t += 10) {
    ids.add(t.toString());
  }
  return ids;
}

String clipIdToLabel(String id) {
  switch (id) {
    case 'you_rolled':
      return 'You rolled';
    case 'and':
      return 'and';
    case 'total':
      return 'Total';
    default:
      return id;
  }
}

/// Setup screen: list of clips with Record / Import / Play.
class RecordedVoiceoverSetupScreen extends StatefulWidget {
  const RecordedVoiceoverSetupScreen({
    super.key,
    required this.recordedVoiceover,
    required this.onBack,
  });

  final RecordedVoiceover recordedVoiceover;
  final VoidCallback onBack;

  @override
  State<RecordedVoiceoverSetupScreen> createState() =>
      _RecordedVoiceoverSetupScreenState();
}

class _RecordedVoiceoverSetupScreenState
    extends State<RecordedVoiceoverSetupScreen> {
  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  final AudioPlayer _player = AudioPlayer();
  bool _recorderReady = false;
  String? _recordingId;

  @override
  void initState() {
    super.initState();
    _initRecorder();
  }

  Future<void> _initRecorder() async {
    final ok = await Permission.microphone.request().isGranted;
    if (!ok) return;
    await _recorder.openRecorder();
    if (mounted) setState(() => _recorderReady = _recorder.isStopped);
  }

  @override
  void dispose() {
    _recorder.closeRecorder();
    _player.dispose();
    super.dispose();
  }

  Future<String> _getRecordPath(String id) async {
    final dir = await getApplicationDocumentsDirectory();
    final voiceDir = Directory('${dir.path}/voiceover');
    if (!await voiceDir.exists()) await voiceDir.create(recursive: true);
    return '${voiceDir.path}/$id.aac';
  }

  Future<void> _record(String id) async {
    if (!_recorderReady) return;
    setState(() => _recordingId = id);
    final path = await _getRecordPath(id);
    await _recorder.startRecorder(toFile: path, codec: Codec.aacADTS);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    await _recorder.stopRecorder();
    await widget.recordedVoiceover.setClipPath(id, path);
    setState(() => _recordingId = null);
  }

  Future<void> _import(String id) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: false,
    );
    if (result == null || result.files.single.path == null) return;
    final path = result.files.single.path!;
    await widget.recordedVoiceover.setClipPath(id, path);
    setState(() {});
  }

  Future<void> _play(String id) async {
    final path = widget.recordedVoiceover.getClipPath(id);
    if (path == null) return;
    await _player.play(DeviceFileSource(path));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ids = requiredVoiceoverClipIds;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Setup voiceover'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onBack,
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: ids.length,
        itemBuilder: (context, index) {
          final id = ids[index];
          final path = widget.recordedVoiceover.getClipPath(id);
          final isRecording = _recordingId == id;

          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(
                clipIdToLabel(id),
                style: theme.textTheme.titleMedium,
              ),
              subtitle: Text(path != null ? 'Recorded' : 'Not recorded'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      isRecording ? Icons.stop : Icons.mic,
                      color: isRecording ? Colors.red : null,
                    ),
                    onPressed: isRecording || !_recorderReady
                        ? null
                        : () => _record(id),
                  ),
                  IconButton(
                    icon: const Icon(Icons.upload_file),
                    onPressed: () => _import(id),
                  ),
                  if (path != null)
                    IconButton(
                      icon: const Icon(Icons.play_arrow),
                      onPressed: () => _play(id),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
