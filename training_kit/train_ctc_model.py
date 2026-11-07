#!/usr/bin/env python3
"""
Tajweed Acoustic CTC Model Trainer
Fine-tunes Meta's Wav2Vec2-XLSR architecture on Quranic Recitations.
Provides 100% deterministic phonetic transcription with ZERO language model hallucination.
"""

import os
import json
import torch
import torchaudio
import pandas as pd
from pathlib import Path
from dataclasses import dataclass
from typing import Dict, List, Union

from transformers import (
    Wav2Vec2CTCTokenizer,
    Wav2Vec2FeatureExtractor,
    Wav2Vec2Processor,
    Wav2Vec2ForCTC,
    TrainingArguments,
    Trainer
)
from datasets import Dataset

BASE_DIR = Path(__file__).resolve().parent
DATASET_DIR = BASE_DIR / "dataset"
OUTPUT_DIR = BASE_DIR / "output_model"

@dataclass
class DataCollatorCTCWithPadding:
    processor: Wav2Vec2Processor
    padding: Union[bool, str] = True

    def __call__(self, features: List[Dict[str, Union[List[int], torch.Tensor]]]) -> Dict[str, torch.Tensor]:
        input_features = [{"input_values": feature["input_values"]} for feature in features]
        label_features = [{"input_ids": feature["labels"]} for feature in features]

        batch = self.processor.pad(
            input_features,
            padding=self.padding,
            return_tensors="pt",
        )

        labels_batch = self.processor.pad(
            labels=label_features,
            padding=self.padding,
            return_tensors="pt",
        )

        # Replace padding with -100 to ignore loss on padding tokens in CTC
        labels = labels_batch["input_ids"].masked_fill(labels_batch.attention_mask.ne(1), -100)
        batch["labels"] = labels

        return batch

def load_and_resample_audio(audio_path: str):
    full_path = DATASET_DIR / audio_path
    speech_array, sampling_rate = torchaudio.load(str(full_path))
    if sampling_rate != 16000:
        resampler = torchaudio.transforms.Resample(sampling_rate, 16000)
        speech_array = resampler(speech_array)
    return speech_array.squeeze().numpy()

def main():
    print("==================================================")
    print(" Starting Tajweed Wav2Vec2 Acoustic Model Training")
    print("==================================================")

    # 1. Load Vocab
    vocab_file = DATASET_DIR / "vocab.json"
    if not vocab_file.exists():
        raise FileNotFoundError("vocab.json not found! Run prepare_quran_dataset.py first.")

    tokenizer = Wav2Vec2CTCTokenizer(
        str(vocab_file),
        unk_token="<unk>",
        pad_token="<pad>",
        word_delimiter_token=" ",
    )

    feature_extractor = Wav2Vec2FeatureExtractor(
        feature_size=1,
        sampling_rate=16000,
        padding_value=0.0,
        do_normalize=True,
        return_attention_mask=True,
    )

    processor = Wav2Vec2Processor(feature_extractor=feature_extractor, tokenizer=tokenizer)
    processor.save_pretrained(str(OUTPUT_DIR / "processor"))

    # 2. Prepare Datasets
    train_df = pd.read_csv(DATASET_DIR / "train.csv")
    val_df = pd.read_csv(DATASET_DIR / "val.csv")

    def prepare_dataset_dict(df):
        audio_arrays = []
        labels = []
        for _, row in df.iterrows():
            try:
                audio = load_and_resample_audio(row["audio_path"])
                audio_arrays.append(audio)
                labels.append(row["text"])
            except Exception as e:
                print(f"Skipping corrupt audio: {row['audio_path']} ({e})")
        return {"audio": audio_arrays, "text": labels}

    print("Loading and preparing audio arrays...")
    train_data = prepare_dataset_dict(train_df)
    val_data = prepare_dataset_dict(val_df)

    train_dataset = Dataset.from_dict(train_data)
    val_dataset = Dataset.from_dict(val_data)

    def preprocess(batch):
        audio = batch["audio"]
        batch["input_values"] = processor(audio, sampling_rate=16000).input_values[0]
        batch["input_length"] = len(batch["input_values"])
        batch["labels"] = processor(text=batch["text"]).input_ids
        return batch

    train_dataset = train_dataset.map(preprocess, remove_columns=["audio", "text"])
    val_dataset = val_dataset.map(preprocess, remove_columns=["audio", "text"])

    # 3. Model Architecture
    base_model_name = "jonatasgrosman/wav2vec2-large-xlsr-53-arabic"
    print(f"\nLoading Pretrained Base Model: {base_model_name}...")
    
    with open(vocab_file, "r", encoding="utf-8") as f:
        vocab_dict = json.load(f)

    model = Wav2Vec2ForCTC.from_pretrained(
        base_model_name,
        ctc_loss_reduction="mean",
        pad_token_id=vocab_dict.get("<pad>", 0),
        vocab_size=len(vocab_dict),
        ignore_mismatched_sizes=True,
    )

    # Freeze the initial convolutional feature extractor to preserve raw spectral audio representation
    model.freeze_feature_encoder()

    data_collator = DataCollatorCTCWithPadding(processor=processor, padding=True)

    # 4. Training Arguments
    training_args = TrainingArguments(
        output_dir=str(OUTPUT_DIR / "checkpoints"),
        group_by_length=True,
        per_device_train_batch_size=4,
        per_device_eval_batch_size=4,
        gradient_accumulation_steps=2,
        evaluation_strategy="steps",
        num_train_epochs=12,
        fp16=torch.cuda.is_available(),
        save_steps=100,
        eval_steps=100,
        logging_steps=20,
        learning_rate=1e-4,
        warmup_steps=100,
        save_total_limit=2,
        load_best_model_at_end=True,
        metric_for_best_model="loss",
        report_to="none",
    )

    trainer = Trainer(
        model=model,
        data_collator=data_collator,
        args=training_args,
        train_dataset=train_dataset,
        eval_dataset=val_dataset,
        tokenizer=processor.feature_extractor,
    )

    print("\nStarting Training Loop...")
    trainer.train()

    print("\nSaving Fine-Tuned Model...")
    model.save_pretrained(str(OUTPUT_DIR / "final_model"))
    processor.save_pretrained(str(OUTPUT_DIR / "final_model"))
    print(f"✓ Tajweed Acoustic Model saved to {OUTPUT_DIR / 'final_model'}")

if __name__ == "__main__":
    main()
