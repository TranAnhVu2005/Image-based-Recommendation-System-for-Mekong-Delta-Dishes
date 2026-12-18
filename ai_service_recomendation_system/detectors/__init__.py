"""
Detectors module for Food AI Service.
Provides BaseDetector interface, dynamic Registry, and standard detectors
for RF-DETR-Medium v5, RT-DETR, and future extensions.
"""

from .base import BaseDetector, clamp_bbox, deduplicate_detections
from .registry import (
    register_detector,
    get_detector,
    list_available_detectors,
    DETECTOR_REGISTRY,
)
from .mapping import translate_label, INGREDIENT_CLASSES_EN, EN_TO_VI_MAPPING
from .rtdetr_detector import RTDETRDetector
from .rfdetr_detector import RFDETRDetector

__all__ = [
    "BaseDetector",
    "clamp_bbox",
    "deduplicate_detections",
    "register_detector",
    "get_detector",
    "list_available_detectors",
    "DETECTOR_REGISTRY",
    "translate_label",
    "INGREDIENT_CLASSES_EN",
    "EN_TO_VI_MAPPING",
    "RTDETRDetector",
    "RFDETRDetector",
]
