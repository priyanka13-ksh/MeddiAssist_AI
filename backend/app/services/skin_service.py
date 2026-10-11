import os
import json
import torch
import torch.nn as nn
from torchvision import models, transforms
from PIL import Image

from .risk_service import assess_skin_risk


# --------------------------------------------------
# PATHS
# --------------------------------------------------

BASE_DIR = os.path.dirname(
    os.path.dirname(
        os.path.dirname(os.path.abspath(__file__))
    )
)

MODEL_PATH = os.path.join(
    BASE_DIR,
    "models",
    "skin_model.pth"
)

CLASSES_PATH = os.path.join(
    BASE_DIR,
    "models",
    "skin_classes.json"
)


# --------------------------------------------------
# DEVICE
# --------------------------------------------------

device = torch.device(
    "cuda" if torch.cuda.is_available() else "cpu"
)


# --------------------------------------------------
# LOAD CLASSES
# --------------------------------------------------

with open(CLASSES_PATH, "r") as f:
    CLASSES = json.load(f)


# --------------------------------------------------
# CREATE RESNET18
# --------------------------------------------------

model = models.resnet18(weights=None)

num_features = model.fc.in_features

model.fc = nn.Linear(
    num_features,
    len(CLASSES)
)


# --------------------------------------------------
# LOAD TRAINED MODEL
# --------------------------------------------------

model.load_state_dict(
    torch.load(
        MODEL_PATH,
        map_location=device
    )
)

model = model.to(device)
model.eval()


# --------------------------------------------------
# PREPROCESSING
# Same preprocessing used during training
# --------------------------------------------------

transform = transforms.Compose([
    transforms.Resize((224, 224)),
    transforms.ToTensor(),
    transforms.Normalize(
        mean=[0.485, 0.456, 0.406],
        std=[0.229, 0.224, 0.225]
    )
])


# --------------------------------------------------
# PREDICTION FUNCTION
# --------------------------------------------------

def analyze_skin_image(image_path: str):

    image = Image.open(image_path).convert("RGB")

    image_tensor = transform(image)

    image_tensor = image_tensor.unsqueeze(0)

    image_tensor = image_tensor.to(device)

    with torch.no_grad():

        outputs = model(image_tensor)

        probabilities = torch.softmax(
            outputs,
            dim=1
        )

        confidence, predicted_index = torch.max(
            probabilities,
            dim=1
        )

    predicted_class = CLASSES[
        predicted_index.item()
    ]

    confidence_value = confidence.item()

    risk_level = assess_skin_risk(
        predicted_class,
        confidence_value,
    )

    return {
        "prediction": predicted_class,
        "confidence": round(
            confidence_value,
            4
        ),
        "risk_level": risk_level,
    }