import os
import json
import base64
import tempfile
import subprocess
from pathlib import Path
from typing import Dict, List, Optional

try:
    import numpy as np
    import onnxruntime as ort
    ONNX_AVAILABLE = True
except ImportError:
    ONNX_AVAILABLE = False

BASE_DIR = Path(__file__).resolve().parent
ONNX_MODEL_PATHS = [
    BASE_DIR / "tajweed_acoustic_engine.onnx",
    BASE_DIR.parent / "training_kit" / "tajweed_acoustic_engine.onnx",
]
VOCAB_PATHS = [
    BASE_DIR / "vocab.json",
    BASE_DIR.parent / "training_kit" / "dataset" / "vocab.json",
]

class AcousticTajweedEngine:
    def __init__(self):
        self.session = None
        self.vocab = {}
        self.id2token = {}
        self._init_engine()

    def _init_engine(self):
        if not ONNX_AVAILABLE:
            return

        model_path = next((p for p in ONNX_MODEL_PATHS if p.exists()), None)
        vocab_path = next((p for p in VOCAB_PATHS if p.exists()), None)

        if model_path and vocab_path:
            try:
                opts = ort.SessionOptions()
                opts.intra_op_num_threads = 2
                opts.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
                self.session = ort.InferenceSession(str(model_path), opts)

                with open(vocab_path, "r", encoding="utf-8") as f:
                    self.vocab = json.load(f)
                self.id2token = {v: k for k, v in self.vocab.items()}
                print(f"[AcousticEngine] Loaded custom ONNX model from {model_path}")
            except Exception as e:
                print(f"[AcousticEngine] Failed to load ONNX session: {e}")
                self.session = None

    @property
    def is_ready(self) -> bool:
        return self.session is not None and bool(self.vocab)

    def decode_audio_bytes(self, audio_base64: str) -> Optional[np.ndarray]:
        """Convert Base64 audio into 16kHz float32 NumPy array."""
        try:
            audio_bytes = base64.b64decode(audio_base64)
            with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as in_f:
                in_f.write(audio_bytes)
                in_path = in_f.name

            out_path = in_path + "_16k.wav"
            subprocess.run(
                ["ffmpeg", "-y", "-i", in_path, "-ar", "16000", "-ac", "1", out_path],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                check=True
            )

            # Read raw 16kHz PCM
            import wave
            with wave.open(out_path, "rb") as wf:
                raw_data = wf.readframes(wf.getnframes())
                audio_np = np.frombuffer(raw_data, dtype=np.int16).astype(np.float32) / 32768.0

            os.remove(in_path)
            os.remove(out_path)
            return audio_np
        except Exception as e:
            print(f"[AcousticEngine] Audio decoding error: {e}")
            return None

    def evaluate(
        self,
        audio_base64: str,
        expected_verse: str,
        expected_words: List[str],
        is_hafiz_strict: bool = False
    ) -> Optional[Dict]:
        if not self.is_ready:
            return None

        audio_np = self.decode_audio_bytes(audio_base64)
        if audio_np is None or len(audio_np) < 1600: # less than 0.1s
            return {
                "score": 0,
                "transcription": "",
                "coach_tip": "Audio too short or silent.",
                "words": [{"word": w, "status": "skipped", "matched": False, "feedback": "Silence"} for w in expected_words]
            }

        # Normalize audio input (zero mean, unit variance)
        audio_norm = (audio_np - np.mean(audio_np)) / (np.std(audio_np) + 1e-7)
        input_tensor = np.expand_dims(audio_norm, axis=0).astype(np.float32)

        # Run ONNX inference
        outputs = self.session.run(None, {"input_values": input_tensor})
        logits = outputs[0][0] # [time_frames, num_classes]

        # Greedy CTC Alignment
        pad_id = self.vocab.get("<pad>", 0)
        decoded_tokens = []
        prev = None

        for frame in logits:
            best_idx = int(np.argmax(frame))
            if best_idx != pad_id and best_idx != prev:
                token = self.id2token.get(best_idx, "")
                if token not in ["<s>", "</s>", "<unk>", "<pad>"]:
                    decoded_tokens.append(token)
            prev = best_idx

        transcription = "".join(decoded_tokens).strip()

        # Deterministic Word & Makharij Audit
        words_out = []
        matched_count = 0
        makharij_errors = []

        # Acoustic Makharij audits
        ayn_error = "ع" in expected_verse and "ع" not in transcription
        taa_error = "ط" in expected_verse and "ط" not in transcription and "ت" in transcription
        saad_error = "ص" in expected_verse and "ص" not in transcription and "س" in transcription
        daad_error = "ض" in expected_verse and "ض" not in transcription
        haa_error = "ح" in expected_verse and "ح" not in transcription and "ه" in transcription

        if ayn_error: makharij_errors.append("Makhraj error on Ayn (ع)")
        if taa_error: makharij_errors.append("Makhraj error on Taa (ط)")
        if saad_error: makharij_errors.append("Makhraj error on Saad (ص)")
        if daad_error: makharij_errors.append("Makhraj error on Daad (ض)")
        if haa_error: makharij_errors.append("Makhraj error on Haa (ح)")

        for w in expected_words:
            # Clean diacritics for simple match
            w_clean = "".join(c for c in w if c in self.vocab and c != " ")
            found = w_clean in transcription.replace(" ", "") if w_clean else False
            status = "correct" if found else "mispronounced"
            matched = found
            fb = "Accurate" if found else "Word mispronounced or skipped"

            if "ع" in w and ayn_error:
                status, matched, fb = "mispronounced", False, "Makhraj error: Ayn articulated without throat squeeze"
            elif "ط" in w and taa_error:
                status, matched, fb = "mispronounced", False, "Makhraj error: Said thin (ت) instead of palate-sealed (ط)"
            elif "ص" in w and saad_error:
                status, matched, fb = "mispronounced", False, "Makhraj error: Substituted heavy (ص) with light (س)"
            elif "ض" in w and daad_error:
                status, matched, fb = "mispronounced", False, "Makhraj error: Lateral tongue Daad (ض) not detected"
            elif "ح" in w and haa_error:
                status, matched, fb = "mispronounced", False, "Makhraj error: Middle-throat rasp (ح) not detected"

            if matched and status == "correct":
                matched_count += 1

            words_out.append({
                "word": w,
                "status": status,
                "matched": matched,
                "feedback": fb
            })

        total = len(expected_words)
        if total == 0:
            return {"score": 0, "transcription": transcription, "words": []}

        # If user spoke wrong words entirely:
        if matched_count == 0:
            score = 0
            tip = "The recited words do not match this verse."
        else:
            base = (matched_count / total) * 100.0 - (len(makharij_errors) * 25.0)
            if len(makharij_errors) > 0:
                base = min(base, 40.0)
            if len(makharij_errors) >= 2 or matched_count <= (total / 2):
                base = min(base, 20.0)
            if is_hafiz_strict and len(makharij_errors) > 0:
                base = min(base, 25.0)
            score = max(0, min(100, int(round(base))))
            tip = makharij_errors[0] if makharij_errors else "Muntaz! Recitation verified by acoustic model."

        return {
            "score": score,
            "transcription": transcription,
            "coach_tip": tip,
            "phonetic_audit": {
                "letter_ayn_analysis": "FAIL: Missing constriction" if ayn_error else "Pass",
                "letter_taa_analysis": "FAIL: Thin Taa" if taa_error else "Pass",
                "letter_saad_analysis": "FAIL: Light Seen" if saad_error else "Pass",
                "letter_daad_analysis": "FAIL: Lateral molar missing" if daad_error else "Pass",
                "letter_haa_analysis": "FAIL: Throat rasp missing" if haa_error else "Pass",
            },
            "words": words_out,
            "model_used": "Faaris-Custom-Acoustic-ONNX-v1"
        }

acoustic_engine = AcousticTajweedEngine()
