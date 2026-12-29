import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../core/android_app_id.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/notifications/adhan_downloads.dart';
import '../../../../core/notifications/adhan_sound.dart';
import '../../../settings/service/settings_database.dart';

String _lengthLabel(AppLocalizations l10n, AdhanLength length) =>
    switch (length) {
      AdhanLength.full => l10n.adhanLengthFull,
      AdhanLength.takbeer => l10n.adhanLengthTakbeer,
    };

/// E.g. "Mishary Alafasy · Takbeer only".
String adhanSoundLabel(BuildContext context, AdhanSound sound) {
  final voice = sound.voice.displayName(
    Localizations.localeOf(context).languageCode,
  );
  return '$voice · ${_lengthLabel(context.l10n, sound.length)}';
}

/// Chooses the length and the caller of an adhan, with a preview of each.
class AdhanSoundPicker extends StatefulWidget {
  const AdhanSoundPicker({
    super.key,
    required this.sound,
    required this.onChanged,
  });

  final AdhanSound sound;
  final ValueChanged<AdhanSound> onChanged;

  @override
  State<AdhanSoundPicker> createState() => _AdhanSoundPickerState();
}

class _AdhanSoundPickerState extends State<AdhanSoundPicker> {
  final _downloading = <AdhanVoice>{};
  AdhanVoice? _lastTapped;
  AdhanVoice? _failed;

  /// Whether [voice] is on the phone, after downloading it if needed. The
  /// first time, that asks the user; a yes also brings the other voices, in
  /// the background.
  Future<bool> _prepare(AdhanVoice voice) async {
    if (await AdhanDownloads.isReady(voice)) return true;
    if (!await _downloadsAllowed() || !mounted) return false;
    setState(() {
      _downloading.add(voice);
      _failed = null;
    });
    try {
      await AdhanDownloads.ensure(voice);
      unawaited(AdhanDownloads.ensureAll());
      return true;
    } catch (e) {
      debugPrint('Adhan download failed: $e');
      if (mounted) setState(() => _failed = voice);
      return false;
    } finally {
      if (mounted) setState(() => _downloading.remove(voice));
    }
  }

  Future<bool> _downloadsAllowed() async {
    if (await SettingsDatabase().getAdhanDownloadsAccepted()) return true;
    if (!mounted) return false;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = context.l10n;
        return AlertDialog(
          title: Text(l10n.adhanDownloadPromptTitle),
          content: Text(
            l10n.adhanDownloadPromptBody(AdhanDownloads.totalMegabytes),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.overlayPermissionNotNow),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.adhanDownloadPromptAccept),
            ),
          ],
        );
      },
    );
    if (accepted != true) return false;
    await SettingsDatabase().setAdhanDownloadsAccepted();
    return true;
  }

  Future<void> _choose(AdhanVoice voice) async {
    _lastTapped = voice;
    final ready = await _prepare(voice);
    // Another voice may have been tapped during the download.
    if (!ready || !mounted || _lastTapped != voice) return;
    widget.onChanged(widget.sound.copyWith(voice: voice));
  }

  @override
  Widget build(BuildContext context) {
    final AdhanSoundPicker(:sound, :onChanged) = widget;
    final languageCode = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final length in AdhanLength.values)
              ChoiceChip(
                label: Text(_lengthLabel(context.l10n, length)),
                selected: length == sound.length,
                onSelected: (_) => onChanged(sound.copyWith(length: length)),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (final voice in AdhanVoice.values)
          // Its own Material, or a card's background hides the ink splash.
          Material(
            type: MaterialType.transparency,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                voice == sound.voice
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color:
                    voice == sound.voice
                        ? Theme.of(context).colorScheme.primary
                        : null,
              ),
              title: Text(voice.displayName(languageCode)),
              selected: voice == sound.voice,
              subtitle:
                  _failed == voice
                      ? Text(
                        context.l10n.adhanDownloadFailed,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      )
                      : null,
              trailing: AdhanPreviewButton(
                sound: sound.copyWith(voice: voice),
                loading: _downloading.contains(voice),
                prepare: () => _prepare(voice),
              ),
              onTap: () => _choose(voice),
            ),
          ),
      ],
    );
  }
}

/// Plays [sound] using its own AudioPlayer instance (kept separate from the
/// Quran feature's shared player) so it doesn't interfere with any Quran
/// playback in progress. Starting one preview stops any other.
class AdhanPreviewButton extends StatefulWidget {
  const AdhanPreviewButton({
    super.key,
    required this.sound,
    this.loading = false,
    this.prepare,
  });

  final AdhanSound sound;

  /// Shows a spinner instead of the button.
  final bool loading;

  /// Runs before playing; false means there is nothing to play.
  final Future<bool> Function()? prepare;

  @override
  State<AdhanPreviewButton> createState() => _AdhanPreviewButtonState();
}

class _AdhanPreviewButtonState extends State<AdhanPreviewButton> {
  static _AdhanPreviewButtonState? _current;

  // Created on first use: a list of voices shouldn't open a player for each.
  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _stateSubscription;
  bool _playing = false;

  @override
  void didUpdateWidget(AdhanPreviewButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sound != widget.sound && _playing) unawaited(_stop());
  }

  @override
  void dispose() {
    if (_current == this) _current = null;
    _stateSubscription?.cancel();
    _player?.dispose();
    super.dispose();
  }

  AudioPlayer _createPlayer() {
    final player = AudioPlayer();
    _stateSubscription = player.playerStateStream.listen((state) {
      if (!mounted) return;
      if (state.processingState == ProcessingState.completed) {
        setState(() => _playing = false);
      }
    });
    return player;
  }

  Future<void> _stop() async {
    _playing = false;
    await _player?.stop();
    if (mounted) setState(() {});
  }

  Future<void> _toggle() async {
    if (_playing) return _stop();
    if (_current != this) await _current?._stop();
    if (!mounted) return;
    _current = this;
    setState(() => _playing = true);
    if (!(await widget.prepare?.call() ?? true)) {
      if (mounted) setState(() => _playing = false);
      return;
    }
    // Stopped, left, or another preview started during the download.
    if (!mounted || !_playing) return;
    final player = _player ??= _createPlayer();
    try {
      if (!widget.sound.voice.isBundled) {
        final recording = await AdhanDownloads.file(widget.sound);
        await player.setFilePath(recording.path);
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        await player.setUrl(
          'android.resource://$androidAppId/raw/'
          '${widget.sound.androidResource}',
        );
      } else {
        await player.setAsset('assets/audio/adhan_alafasy.mp3');
      }
      if (_playing) await player.play();
    } on PlayerInterruptedException {
      // Stopped while it was still loading.
    } catch (e, st) {
      debugPrint('Adhan preview failed: $e\n$st');
      if (mounted) setState(() => _playing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) {
      return const SizedBox.square(
        dimension: 48,
        child: Padding(
          padding: EdgeInsets.all(14),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return IconButton(
      tooltip:
          _playing ? context.l10n.stopTooltip : context.l10n.previewTooltip,
      icon: Icon(
        _playing ? Icons.stop_circle_outlined : Icons.play_circle_outline,
      ),
      onPressed: _toggle,
    );
  }
}
