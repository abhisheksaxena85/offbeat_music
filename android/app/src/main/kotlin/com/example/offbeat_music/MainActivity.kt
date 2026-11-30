package com.example.offbeat_music

import com.example.offbeat_music.library.MusicLibraryPlugin
import com.example.offbeat_music.player.SourceCheckPlugin
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine

// AudioServiceActivity (WI-024, ADR-006): the activity and the background
// audio service share audio_service's cached engine. A plain FlutterActivity
// would make audio_service start a second engine (and run main() twice).
class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Called again when the activity reattaches to the cached engine;
        // the registry ignores a second plugin of the same class.
        flutterEngine.plugins.add(MusicLibraryPlugin())
        flutterEngine.plugins.add(SourceCheckPlugin())
    }
}
