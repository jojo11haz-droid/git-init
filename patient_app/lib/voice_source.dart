// Turns a downloaded voice memo into something the audio player can open:
// a temporary file on phones, a data: URL in the browser. Chosen at compile
// time, like recording_bytes.dart.
export 'voice_source_io.dart'
    if (dart.library.js_interop) 'voice_source_web.dart';
