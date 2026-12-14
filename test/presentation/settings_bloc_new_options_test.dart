import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resonance/domain/settings_repository.dart';
import 'package:resonance/presentation/blocs/settings_bloc.dart';
import 'package:resonance/presentation/blocs/settings_event.dart';
import 'package:resonance/presentation/blocs/settings_state.dart';

class _MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  late _MockSettingsRepository repository;

  setUp(() {
    repository = _MockSettingsRepository();
    when(() => repository.getThemeMode())
        .thenAnswer((_) async => DomainThemeMode.dark);
    when(() => repository.getKeepPositionEnabled())
        .thenAnswer((_) async => true);
    when(() => repository.getAccentColorKey())
        .thenAnswer((_) async => 'dynamic');
    when(() => repository.getFilterShortAudio()).thenAnswer((_) async => false);
    when(() => repository.getAmoledDark()).thenAnswer((_) async => false);
    when(() => repository.getCrossfadeSec()).thenAnswer((_) async => 0);
    when(() => repository.getProgressBarStyle())
        .thenAnswer((_) async => 'wave');
    when(() => repository.getStereoBalance()).thenAnswer((_) async => 0.0);
    when(() => repository.getReplayGainEnabled()).thenAnswer((_) async => true);
    when(() => repository.getStatsOverlayEnabled())
        .thenAnswer((_) async => false);
    when(() => repository.getResumeMinDurationMin()).thenAnswer((_) async => 0);
    when(() => repository.saveStatsOverlayEnabled(any()))
        .thenAnswer((_) async {});
    when(() => repository.saveResumeMinDurationMin(any()))
        .thenAnswer((_) async {});
  });

  blocTest<SettingsBloc, SettingsState>(
    'ToggleStatsOverlayEvent emits and persists statsOverlayEnabled',
    build: () => SettingsBloc(repository),
    act: (bloc) => bloc.add(const ToggleStatsOverlayEvent(true)),
    expect: () => [const SettingsState(statsOverlayEnabled: true)],
    verify: (_) {
      verify(() => repository.saveStatsOverlayEnabled(true)).called(1);
    },
  );

  blocTest<SettingsBloc, SettingsState>(
    'ChangeResumeMinDurationEvent emits and persists resumeMinDurationMin',
    build: () => SettingsBloc(repository),
    act: (bloc) => bloc.add(const ChangeResumeMinDurationEvent(15)),
    expect: () => [const SettingsState(resumeMinDurationMin: 15)],
    verify: (_) {
      verify(() => repository.saveResumeMinDurationMin(15)).called(1);
    },
  );

  blocTest<SettingsBloc, SettingsState>(
    'LoadSettingsEvent loads statsOverlayEnabled and resumeMinDurationMin',
    setUp: () {
      when(() => repository.getStatsOverlayEnabled())
          .thenAnswer((_) async => true);
      when(() => repository.getResumeMinDurationMin())
          .thenAnswer((_) async => 10);
    },
    build: () => SettingsBloc(repository),
    act: (bloc) => bloc.add(const LoadSettingsEvent()),
    expect: () => [
      const SettingsState(
        statsOverlayEnabled: true,
        resumeMinDurationMin: 10,
        isLoaded: true,
      ),
    ],
  );
}
