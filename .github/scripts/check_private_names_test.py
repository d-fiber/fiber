"""Tests of check_private_names.py.

The private names are built from parts, so this file never spells one.
"""

import importlib.util
import pathlib
import unittest

SPEC = importlib.util.spec_from_file_location(
    "check_private_names", pathlib.Path(__file__).with_name("check_private_names.py")
)
CHECK = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(CHECK)

SCRIBE = "fiber" + "_" + "scribe"
BACKEND_CORE = "fiber" + "_" + "backend" + "_" + "core"


def names_private(line):
    return any(True for _ in CHECK.findings("file", line))


class PublicPackagesTest(unittest.TestCase):
    def test_public_packages_that_extend_a_private_name_pass(self):
        # Arrange
        lines = [
            "- 'package:fiber_scribe_services/fiber_scribe_services.dart'",
            "- 'package:fiber_scribe_backend/fiber_scribe_backend.dart'",
        ]

        # Act
        results = [names_private(line) for line in lines]

        # Assert
        self.assertEqual(results, [False, False])

    def test_private_name_is_still_found(self):
        # Arrange
        line = "import 'package:" + SCRIBE + "/" + SCRIBE + ".dart';"

        # Act
        result = names_private(line)

        # Assert
        self.assertTrue(result)

    def test_private_name_beside_a_public_one_is_still_found(self):
        # Arrange
        line = "fiber_scribe_services and " + SCRIBE + "_cli"

        # Act
        result = names_private(line)

        # Assert
        self.assertTrue(result)

    def test_renamed_engine_repository_is_found(self):
        # Arrange
        line = "a clone of " + BACKEND_CORE + " beside"

        # Act
        result = names_private(line)

        # Assert
        self.assertTrue(result)


if __name__ == "__main__":
    unittest.main()
