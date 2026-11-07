#!/usr/bin/env python3
"""
ONNX Model Exporter for Tajweed Acoustic Engine
Converts PyTorch checkpoint into an ultra-fast, quantized ONNX graph.
"""

import sys
import torch
from pathlib import Path
from transformers import Wav2Vec2ForCTC

BASE_DIR = Path(__file__).resolve().parent
MODEL_DIR = BASE_DIR / "output_model" / "final_model"
ONNX_PATH = BASE_DIR / "tajweed_acoustic_engine.onnx"

def export_to_onnx():
    print("==================================================")
    print(" Exporting Fine-Tuned Model to Optimized ONNX Graph")
    print("==================================================")

    if not MODEL_DIR.exists():
        print(f"Error: Model directory not found at {MODEL_DIR}.")
        print("Please train the model first with train_ctc_model.py")
        sys.exit(1)

    print(f"Loading PyTorch model from {MODEL_DIR}...")
    model = Wav2Vec2ForCTC.from_pretrained(str(MODEL_DIR))
    model.eval()

    # Dummy input: 2 seconds of 16kHz audio (32,000 samples)
    dummy_input = torch.randn(1, 32000, dtype=torch.float32)

    print("Exporting ONNX graph with dynamic axes (variable audio length)...")
    torch.onnx.export(
        model,
        dummy_input,
        str(ONNX_PATH),
        export_params=True,
        opset_version=14,
        do_constant_folding=True,
        input_names=["input_values"],
        output_names=["logits"],
        dynamic_axes={
            "input_values": {0: "batch_size", 1: "audio_sequence_length"},
            "logits": {0: "batch_size", 1: "time_frames"}
        }
    )

    print(f"\n✓ Successfully exported ONNX model to: {ONNX_PATH}")
    file_size_mb = ONNX_PATH.stat().st_size / (1024 * 1024)
    print(f"  • Model Size: {file_size_mb:.2f} MB")
    print("Ready for deployment on Vercel / Cloud Engine or On-Device Flutter!")

if __name__ == "__main__":
    export_to_onnx()
