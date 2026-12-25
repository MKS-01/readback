from readback.config import CsmTTSConfig, CsmVoicePrompt
from readback.tts.csm_engine import sample_path_for


def test_clone_voice_gives_its_clip_and_unknown_voice_gives_nothing():
    clone = CsmVoicePrompt(name="alpha", label="Alpha", wav="/clips/alpha.wav", ref_text="hi")
    cfg = CsmTTSConfig(voices=[clone])

    assert sample_path_for(cfg, "alpha") == "/clips/alpha.wav"
    assert sample_path_for(cfg, "bravo") is None
