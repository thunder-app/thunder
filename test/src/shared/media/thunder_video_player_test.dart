import 'package:flutter/services.dart';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
// Used to fake the platform player. It is a transitive dependency of video_player.
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'package:thunder/src/core/services/connectivity_service.dart';
import 'package:thunder/src/core/services/preferences_store.dart';
import 'package:thunder/src/core/state/network_checker_cubit.dart';
import 'package:thunder/src/features/settings/api.dart';
import 'package:thunder/src/shared/media/thunder_video_player.dart';

import '../../../helpers/test_setup.dart';
import '../../../helpers/widget_test_harness.dart';

class _FakeConnectivityService implements ConnectivityService {
  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => const Stream.empty();
}

class _FakeVideoPlayerPlatform extends VideoPlayerPlatform {
  @override
  Future<void> init() async {}

  @override
  Future<void> dispose(int playerId) async {}

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async => 1;

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => Stream.value(VideoEvent(eventType: VideoEventType.initialized, duration: const Duration(seconds: 10), size: const Size(160, 90)));

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> play(int playerId) async {}

  @override
  Future<void> pause(int playerId) async {}

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;

  @override
  Widget buildViewWithOptions(VideoViewOptions options) => const SizedBox.shrink();
}

void main() {
  setUpAll(setUpRepositoryTests);

  testWidgets('restores the system bars when closed in fullscreen', (tester) async {
    VideoPlayerPlatform.instance = _FakeVideoPlayerPlatform();

    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method.startsWith('SystemChrome.setEnabledSystemUI')) calls.add(call);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await pumpLocalizedWidget(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => VideoPreferencesCubit(preferencesStore: const UserPreferencesStore())),
          BlocProvider(create: (_) => NetworkCheckerCubit(connectivityService: _FakeConnectivityService())),
        ],
        child: const ThunderVideoPlayer(videoUrl: 'https://example.com/video.mp4', postId: null),
      ),
    );

    tester.widget<VideoPlayerControls>(find.byType(VideoPlayerControls)).onToggleFullScreen();
    await tester.pump();
    expect(calls.last.arguments, 'SystemUiMode.immersiveSticky');

    // Closing the page removes the player while it is still in fullscreen.
    await tester.pumpWidget(const SizedBox.shrink());
    expect(calls.last.arguments, isNot('SystemUiMode.immersiveSticky'));
  });
}
