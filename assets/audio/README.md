# Audio

The .wav files in this directory are **synthesised placeholder effects generated
by script** (noise bursts, sweeps and filtered impacts) so the audio pipeline
(`autoload/audio_manager.gd`, pooled 2D/3D players) is fully functional. They are
not field recordings and must not be presented as final sound design.

Replace them with licensed recordings keeping the same file names:

    shot_m24.wav  shot_barrett.wav  reload.wav  footstep.wav
    impact.wav    ui_click.wav      mission_alert.wav   wind.wav

Any name referenced by `AudioManager.play()` / `play_at()` resolves to
`res://assets/audio/<name>.wav`.
