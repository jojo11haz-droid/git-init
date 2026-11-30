import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Browser: play straight from memory.
Future<Source> voiceSource(Uint8List bytes, String mime, String ext) async =>
    UrlSource('data:$mime;base64,${base64Encode(bytes)}', mimeType: mime);
