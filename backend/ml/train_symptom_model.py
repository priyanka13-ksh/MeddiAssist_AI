"""
MedVision AI — Symptom AI Model Training & Evaluation Pipeline (Phase 4)

This script:
1. Downloads and cleans the benchmark 132-symptom, 41-disease dataset.
2. Performs data preprocessing, feature validation, and LabelEncoding.
3. Splits data into train, validation, and holdout test sets.
4. Trains and evaluates:
   - Logistic Regression
   - Random Forest Classifier
   - XGBoost Classifier
5. Computes Accuracy, Precision, Recall, F1-score (Macro & Weighted), and Confusion Matrix.
6. Performs 5-Fold Stratified Cross Validation.
7. Selects and serializes the best performing model and preprocessors to backend/models/.
"""

import json
from pathlib import Path
import urllib.request

import joblib
import numpy as np
import pandas as pd
from sklearn.ensemble import RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (
    accuracy_score,
    classification_report,
    confusion_matrix,
    f1_score,
    precision_score,
    recall_score,
)
from sklearn.model_selection import StratifiedKFold, cross_val_score, train_test_split
from sklearn.preprocessing import LabelEncoder
from xgboost import XGBClassifier


# ---------------------------------------------------------------------------
# PATHS CONFIGURATION
# ---------------------------------------------------------------------------
BASE_DIR = Path(__file__).resolve().parents[1]
DATA_DIR = BASE_DIR / "data"
MODEL_DIR = BASE_DIR / "models"

DATA_DIR.mkdir(parents=True, exist_ok=True)
MODEL_DIR.mkdir(parents=True, exist_ok=True)

TRAIN_DATA_PATH = DATA_DIR / "training_data.csv"
TEST_DATA_PATH = DATA_DIR / "test_data.csv"

TRAIN_URL = (
    "https://raw.githubusercontent.com/anujdutt9/Disease-Prediction-from-Symptoms/master/dataset/training_data.csv"
)
TEST_URL = (
    "https://raw.githubusercontent.com/anujdutt9/Disease-Prediction-from-Symptoms/master/dataset/test_data.csv"
)


# ---------------------------------------------------------------------------
# 1. DATASET ACQUISITION & CLEANING
# ---------------------------------------------------------------------------
def download_dataset_if_needed():
    """Downloads dataset CSVs from open-source benchmark repository if not locally cached."""
    for path, url in [(TRAIN_DATA_PATH, TRAIN_URL), (TEST_DATA_PATH, TEST_URL)]:
        if not path.exists():
            print(f"[*] Downloading {path.name} from {url}...")
            req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
            with urllib.request.urlopen(req) as resp, open(path, "wb") as f:
                f.write(resp.read())
            print(f"[+] Successfully saved {path.name}")
        else:
            print(f"[✓] {path.name} already exists in {DATA_DIR}")


def load_and_clean_data() -> tuple[pd.DataFrame, pd.DataFrame]:
    """Loads CSV files, strips spurious columns/whitespace, and checks data integrity."""
    download_dataset_if_needed()

    df_train = pd.read_csv(TRAIN_DATA_PATH)
    df_test = pd.read_csv(TEST_DATA_PATH)

    print(f"[*] Raw Train Shape: {df_train.shape}, Raw Test Shape: {df_test.shape}")

    # Remove extra/unnamed columns (e.g. Unnamed: 133 caused by trailing comma)
    for df in [df_train, df_test]:
        unnamed_cols = [c for c in df.columns if "Unnamed" in str(c)]
        if unnamed_cols:
            df.drop(columns=unnamed_cols, inplace=True)

    # Strip whitespace from column names
    df_train.columns = [c.strip() for c in df_train.columns]
    df_test.columns = [c.strip() for c in df_test.columns]

    # Verify no missing values in features or target
    assert df_train.isnull().sum().sum() == 0, "Train dataset contains unexpected missing values!"
    assert df_test.isnull().sum().sum() == 0, "Test dataset contains unexpected missing values!"

    print(f"[+] Cleaned Train Shape: {df_train.shape}, Cleaned Test Shape: {df_test.shape}")
    return df_train, df_test


# ---------------------------------------------------------------------------
# 2. FEATURE ENGINEERING & ENCODING
# ---------------------------------------------------------------------------
def prepare_features(
    df_train: pd.DataFrame, df_test: pd.DataFrame
) -> tuple[pd.DataFrame, pd.Series, pd.DataFrame, pd.Series, list[str], LabelEncoder]:
    """Separates X and y, encodes target labels, and extracts symptom feature column list."""
    target_col = "prognosis"
    symptom_columns = [col for col in df_train.columns if col != target_col]

    X_train = df_train[symptom_columns].astype(int)
    y_train_raw = df_train[target_col].str.strip()

    X_test = df_test[symptom_columns].astype(int)
    y_test_raw = df_test[target_col].str.strip()

    label_encoder = LabelEncoder()
    y_train = pd.Series(label_encoder.fit_transform(y_train_raw))
    y_test = pd.Series(label_encoder.transform(y_test_raw))

    print(f"[+] Number of Symptom Features: {len(symptom_columns)}")
    print(f"[+] Number of Disease Classes: {len(label_encoder.classes_)}")
    print(f"[*] Sample Classes: {list(label_encoder.classes_[:5])} ...")

    return X_train, y_train, X_test, y_test, symptom_columns, label_encoder


# ---------------------------------------------------------------------------
# 3. MODEL TRAINING & COMPARATIVE EVALUATION
# ---------------------------------------------------------------------------
def train_and_evaluate_models(
    X_train: pd.DataFrame,
    y_train: pd.Series,
    X_test: pd.DataFrame,
    y_test: pd.Series,
    label_encoder: LabelEncoder,
) -> dict:
    """Trains Logistic Regression, Random Forest, and XGBoost, evaluating each model."""
    # Split train into train + internal validation set for generalization check
    X_tr, X_val, y_tr, y_val = train_test_split(
        X_train, y_train, test_size=0.2, random_state=42, stratify=y_train
    )

    models = {
        "Logistic Regression": LogisticRegression(
            max_iter=1000,
            C=1.0,
            random_state=42,
        ),
        "Random Forest": RandomForestClassifier(
            n_estimators=100,
            max_depth=None,
            random_state=42,
        ),
        "XGBoost": XGBClassifier(
            n_estimators=100,
            learning_rate=0.1,
            max_depth=6,
            eval_metric="mlogloss",
            random_state=42,
        ),
    }

    results = {}
    cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)

    print("\n" + "=" * 80)
    print(f"{'MODEL EVALUATION & BENCHMARK':^80}")
    print("=" * 80)

    for name, model in models.items():
        print(f"\n---> Training and Evaluating: {name}")

        # 5-Fold Cross Validation on full training set
        cv_scores = cross_val_score(model, X_train, y_train, cv=cv, scoring="accuracy")
        cv_f1_scores = cross_val_score(model, X_train, y_train, cv=cv, scoring="f1_macro")

        # Train on 80% train partition and evaluate on 20% validation partition
        model.fit(X_tr, y_tr)
        val_preds = model.predict(X_val)
        val_acc = accuracy_score(y_val, val_preds)
        val_f1 = f1_score(y_val, val_preds, average="macro")

        # Train on full training set for holdout test evaluation
        model.fit(X_train, y_train)
        test_preds = model.predict(X_test)

        test_acc = accuracy_score(y_test, test_preds)
        test_prec_macro = precision_score(y_test, test_preds, average="macro", zero_division=0)
        test_rec_macro = recall_score(y_test, test_preds, average="macro", zero_division=0)
        test_f1_macro = f1_score(y_test, test_preds, average="macro", zero_division=0)

        test_prec_weighted = precision_score(y_test, test_preds, average="weighted", zero_division=0)
        test_rec_weighted = recall_score(y_test, test_preds, average="weighted", zero_division=0)
        test_f1_weighted = f1_score(y_test, test_preds, average="weighted", zero_division=0)

        cm = confusion_matrix(y_test, test_preds).tolist()
        clf_report = classification_report(
            y_test, test_preds, target_names=label_encoder.classes_, output_dict=True, zero_division=0
        )

        results[name] = {
            "model_obj": model,
            "cv_accuracy_mean": float(np.mean(cv_scores)),
            "cv_accuracy_std": float(np.std(cv_scores)),
            "cv_f1_macro_mean": float(np.mean(cv_f1_scores)),
            "val_accuracy": float(val_acc),
            "val_f1_macro": float(val_f1),
            "test_accuracy": float(test_acc),
            "test_precision_macro": float(test_prec_macro),
            "test_recall_macro": float(test_rec_macro),
            "test_f1_macro": float(test_f1_macro),
            "test_precision_weighted": float(test_prec_weighted),
            "test_recall_weighted": float(test_rec_weighted),
            "test_f1_weighted": float(test_f1_weighted),
            "confusion_matrix": cm,
            "classification_report": clf_report,
        }

        print(f"  • 5-Fold CV Accuracy:  {np.mean(cv_scores):.4f} (±{np.std(cv_scores):.4f})")
        print(f"  • Validation Accuracy: {val_acc:.4f} | Val F1 (Macro): {val_f1:.4f}")
        print(f"  • Test Accuracy:       {test_acc:.4f}")
        print(f"  • Test Precision:      {test_prec_macro:.4f} (Macro) | {test_prec_weighted:.4f} (Weighted)")
        print(f"  • Test Recall:         {test_rec_macro:.4f} (Macro) | {test_rec_weighted:.4f} (Weighted)")
        print(f"  • Test F1-Score:       {test_f1_macro:.4f} (Macro) | {test_f1_weighted:.4f} (Weighted)")

    return results


# ---------------------------------------------------------------------------
# 4. SELECT & SAVE BEST MODEL ARTIFACTS
# ---------------------------------------------------------------------------
def save_artifacts(
    results: dict,
    symptom_columns: list[str],
    label_encoder: LabelEncoder,
):
    """Saves the top-performing model, metadata, and preprocessors."""
    # Rank by holdout test accuracy, then 5-Fold CV accuracy, then Test F1 Macro
    best_name = max(
        results.keys(),
        key=lambda k: (
            results[k]["test_accuracy"],
            results[k]["cv_accuracy_mean"],
            results[k]["test_f1_macro"],
        ),
    )
    best_model = results[best_name]["model_obj"]

    print("\n" + "=" * 80)
    print(f"BEST MODEL SELECTED: {best_name}")
    print("=" * 80)

    # 1. Save symptom_model.pkl (main artifact used by symptom_service.py)
    model_path = MODEL_DIR / "symptom_model.pkl"
    joblib.dump(best_model, model_path)
    print(f"[+] Saved best model ({best_name}) to: {model_path}")

    # 2. Save individual models for reference/grading
    for name, res in results.items():
        slug = name.lower().replace(" ", "_")
        path = MODEL_DIR / f"{slug}_model.pkl"
        joblib.dump(res["model_obj"], path)
        print(f"[+] Saved {name} model to: {path}")

    # 3. Save label_encoder.pkl
    le_path = MODEL_DIR / "label_encoder.pkl"
    joblib.dump(label_encoder, le_path)
    print(f"[+] Saved LabelEncoder ({len(label_encoder.classes_)} classes) to: {le_path}")

    # 4. Save symptom_columns.pkl
    cols_path = MODEL_DIR / "symptom_columns.pkl"
    joblib.dump(symptom_columns, cols_path)
    print(f"[+] Saved Symptom Columns ({len(symptom_columns)} features) to: {cols_path}")

    # 5. Save model_metrics.json
    metrics_export = {
        "best_model": best_name,
        "total_features": len(symptom_columns),
        "total_classes": len(label_encoder.classes_),
        "classes": list(label_encoder.classes_),
        "models": {
            name: {
                k: v
                for k, v in res.items()
                if k != "model_obj"
            }
            for name, res in results.items()
        },
    }

    metrics_path = MODEL_DIR / "model_metrics.json"
    with open(metrics_path, "w", encoding="utf-8") as f:
        json.dump(metrics_export, f, indent=2)
    print(f"[+] Saved comprehensive metrics summary to: {metrics_path}")


# ---------------------------------------------------------------------------
# MAIN ENTRYPOINT
# ---------------------------------------------------------------------------
def main():
    print("[*] Starting Phase 4 Symptom AI Model Training Pipeline...")
    df_train, df_test = load_and_clean_data()
    X_train, y_train, X_test, y_test, symptom_columns, label_encoder = prepare_features(
        df_train, df_test
    )
    results = train_and_evaluate_models(X_train, y_train, X_test, y_test, label_encoder)
    save_artifacts(results, symptom_columns, label_encoder)
    print("\n[V] Phase 4 Model Training & Export Completed Successfully!")


if __name__ == "__main__":
    main()
