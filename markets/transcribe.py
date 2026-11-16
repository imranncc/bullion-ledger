"""Optional local transcription with an injected model. No model downloads."""
from pathlib import Path


def mono16(frames, rate):
    if rate <= 0 or not frames:
        raise ValueError('Missing samples or rate')
    mono = [sum(row)/len(row) for row in frames]
    for i in range((len(mono)*16000+rate-1)//rate):
        j, frac = divmod(i*rate,16000)
        yield mono[j]+(mono[min(j+1,len(mono)-1)]-mono[j])*frac/16000


def transcribe(frames, rate, recognize):
    segments,_ = recognize(list(mono16(frames,rate)),language='en',beam_size=1,condition_on_previous_text=False)
    return [f'[{int(s.start)//60:02}:{int(s.start)%60:02}] {s.text.strip()}' for s in segments if s.text.strip()]


def owned_audio(path, model_dir):
    import soundfile
    import numpy as np
    from faster_whisper import WhisperModel
    model = WhisperModel(str(Path(model_dir).resolve(strict=True)),compute_type='int8',local_files_only=True)
    frames,rate = soundfile.read(path,always_2d=True)
    return transcribe(frames.tolist(),rate,lambda samples,**kw:model.transcribe(np.asarray(samples,dtype='float32'),**kw))
