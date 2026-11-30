import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';

/// Phones: write the clip to a temporary file (deleted by the OS later).
Future<Source> voiceSource(Uint8List bytes, String mime, String ext) async {
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/btw_voice_${DateTime.now().microsecondsSinceEpoch}.$ext');
  await f.writeAsBytes(bytes, flush: true);
  return DeviceFileSource(f.path, mimeType: mime);
}
