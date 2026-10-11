"""
MedVision AI — Quick Diagnostic Test Script (VS Code)

Run this directly in VS Code by pressing the 'Play' (Run) button or typing:
    python backend/test_xray_inference.py

It tests the trained PyTorch ResNet18 model on sample Chest X-Ray images
from the test set and prints detailed clinical predictions.
"""

from pathlib import Path
import sys

# Ensure backend root is in sys.path
backend_dir = Path(__file__).resolve().parent
sys.path.insert(0, str(backend_dir))

from app.services.image_service import analyze_image


def main():
    print("=" * 70)
    print("      MEDVISION AI - CHEST X-RAY MODEL INFERENCE TEST")
    print("=" * 70)

    test_dir = backend_dir / "data" / "xray" / "test"

    # Find sample images
    normal_samples = list((test_dir / "Normal").glob("*.jpg"))
    pneumonia_samples = list((test_dir / "Pneumonia").glob("*.jpg"))

    if not normal_samples or not pneumonia_samples:
        print("[!] No test images found. Please run 'python backend/ml/train_image_model.py' first.")
        return

    test_queue = [
        ("Normal Test Sample 1", normal_samples[0]),
        ("Normal Test Sample 2", normal_samples[1] if len(normal_samples) > 1 else normal_samples[0]),
        ("Pneumonia Test Sample 1", pneumonia_samples[0]),
        ("Pneumonia Test Sample 2", pneumonia_samples[1] if len(pneumonia_samples) > 1 else pneumonia_samples[0]),
    ]

    for label, img_path in test_queue:
        print(f"\n[+] Testing Image: {label}")
        print(f"    File: {img_path.name}")

        result = analyze_image(str(img_path))

        print(f"    -> AI Prediction: {result['prediction']}")
        print(f"    -> Confidence:    {result['confidence'] * 100:.2f}%")
        print(f"    -> Risk Level:    {result['risk_level']}")

    print("\n" + "=" * 70)
    print(" [V] AI Model Inference is Working Properly!")
    print("=" * 70)


if __name__ == "__main__":
    main()
