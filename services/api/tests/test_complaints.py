import re
import unittest

from pydantic import ValidationError

from app.api.routes import ALLOWED_PHOTO_TYPES, PHOTO_SIGNATURES, department_for, new_tracking_code
from app.schemas.complaint import ComplaintCreate


class ComplaintReportingUnitTests(unittest.TestCase):
    def valid_payload(self):
        return {
            "title": "Deep pothole near bus stop",
            "description": "A deep pothole is creating a hazard for two-wheelers.",
            "category": "Roads and Potholes",
            "priority": "high",
            "address": "Sector 17, Vashi Main Road, Navi Mumbai",
            "landmark": "Near Central Bus Bay",
            "latitude": 19.076,
            "longitude": 72.9986,
        }

    def test_tracking_code_uses_public_civic_reference_format(self):
        code = new_tracking_code()
        self.assertRegex(code, re.compile(r"^CIV-\d{4}-[A-Z0-9]{8}$"))

    def test_tracking_codes_are_not_reused_in_small_sample(self):
        codes = {new_tracking_code() for _ in range(100)}
        self.assertEqual(len(codes), 100)

    def test_category_routes_to_expected_department(self):
        self.assertEqual(
            department_for("Roads and Potholes"),
            "Roads & Traffic Engineering Department",
        )
        self.assertEqual(
            department_for("Garbage and Sanitation"),
            "Solid Waste & Sanitation Department",
        )
        self.assertEqual(
            department_for("unknown category"),
            "General Municipal Grievance Cell",
        )

    def test_valid_report_payload_is_normalized(self):
        payload = ComplaintCreate(**self.valid_payload())
        self.assertEqual(payload.title, "Deep pothole near bus stop")
        self.assertEqual(payload.priority, "high")

    def test_invalid_category_is_rejected(self):
        data = self.valid_payload()
        data["category"] = "Unapproved category"
        with self.assertRaises(ValidationError):
            ComplaintCreate(**data)

    def test_invalid_priority_is_rejected(self):
        data = self.valid_payload()
        data["priority"] = "urgent"
        with self.assertRaises(ValidationError):
            ComplaintCreate(**data)

    def test_out_of_range_coordinates_are_rejected(self):
        data = self.valid_payload()
        data["latitude"] = 190
        with self.assertRaises(ValidationError):
            ComplaintCreate(**data)

    def test_only_supported_raster_image_types_are_allowed(self):
        self.assertEqual(set(ALLOWED_PHOTO_TYPES), {"image/jpeg", "image/png", "image/webp"})
        self.assertTrue(PHOTO_SIGNATURES["image/png"](b"\x89PNG\r\n\x1a\npayload"))
        self.assertFalse(PHOTO_SIGNATURES["image/png"](b"<html>not an image</html>"))


if __name__ == "__main__":
    unittest.main()
