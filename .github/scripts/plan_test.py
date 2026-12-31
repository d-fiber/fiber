"""Tests of plan.py, on a small repository built in a temporary folder."""

import importlib.util
import pathlib
import subprocess
import tempfile
import unittest

SPEC = importlib.util.spec_from_file_location("plan", pathlib.Path(__file__).with_name("plan.py"))
PLAN = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PLAN)

FILES = {
    "lint/pubspec.yaml": "name: lint\ndependencies:\n  analysis_server_plugin: ^0.3.0\n",
    "lint/CHANGELOG.md": "## 1.0.0\n",
    "app_lints/pubspec.yaml": "name: app_lints\ndependencies:\n  analysis_server_plugin: ^0.3.0\n  lint: ^1.0.0\n",
    "app_lints/CHANGELOG.md": "## 1.0.0\n",
    "core/pubspec.yaml": "name: core\ndev_dependencies:\n  lint: ^1.0.0\n",
    "core/CHANGELOG.md": "## 1.0.0\n",
    "log/pubspec.yaml": "name: log\ndependencies:\n  core: ^1.0.0\n",
    "log/CHANGELOG.md": "## 1.0.0\n",
    "app/pubspec.yaml": "name: app\ndependencies:\n  log: ^1.0.0\n",
    "app/CHANGELOG.md": "## 1.0.0\n",
    "app/example/pubspec.yaml": "name: app_example\npublish_to: none\ndependencies:\n  app:\n    path: ../\n",
    "tool_user/pubspec.yaml": "name: tool_user\ndev_dependencies:\n  log: ^1.0.0\n",
    "tool_user/CHANGELOG.md": "## 1.0.0\n",
    "leaf/pubspec.yaml": "name: leaf\ndependencies:\n  tool_user: ^1.0.0\n",
    "leaf/CHANGELOG.md": "## 1.0.0\n",
    "backend/pubspec.yaml": "name: backend\npublish_to: none\ndependencies:\n  core: ^1.0.0\n",
    "backend/CHANGELOG.md": "## 1.0.0\n",
    "shared/pubspec.yaml": "name: shared_workspace\npublish_to: none\nworkspace:\n  - one\n  - two\n",
    "shared/one/pubspec.yaml": "name: one\nresolution: workspace\n",
    "shared/one/CHANGELOG.md": "## 1.0.0\n",
    "shared/two/pubspec.yaml": "name: two\nresolution: workspace\n",
    "shared/two/CHANGELOG.md": "## 1.0.0\n",
    "docs/index.mdx": "# Docs\n",
    "README.md": "# Repository\n",
}


class PlanTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.folder = tempfile.TemporaryDirectory()
        root = pathlib.Path(cls.folder.name)
        for path, content in FILES.items():
            (root / path).parent.mkdir(parents=True, exist_ok=True)
            (root / path).write_text(content, encoding="utf-8")
        subprocess.run(["git", "init", "-q"], cwd=root, check=True)
        subprocess.run(["git", "add", "-A"], cwd=root, check=True)
        cls.repository = PLAN.Repository(root)

    @classmethod
    def tearDownClass(cls):
        cls.folder.cleanup()

    def plan(self, *paths):
        return PLAN.plan_of(self.repository, list(paths))

    def test_lists_the_published_and_unpublished_packages_but_no_example(self):
        # Act
        folders = list(self.repository.packages)

        # Assert
        self.assertIn("backend", folders)
        self.assertIn("shared/one", folders)
        self.assertNotIn("app/example", folders)
        self.assertNotIn("shared", folders)
        self.assertFalse(self.repository.packages["backend"].published)

    def test_an_api_change_reaches_the_dependents_through_dependencies(self):
        # Act
        plan = self.plan("core/lib/core.dart")

        # Assert
        self.assertEqual(plan.folders(PLAN.API), ["core"])
        self.assertEqual(plan.tested(), ["app", "backend", "core", "log", "tool_user"])
        self.assertEqual(plan.released(), ["core"])
        self.assertEqual(plan.reason("app"), "depends on log")

    def test_a_dev_dependency_does_not_carry_the_change_further(self):
        # Act
        plan = self.plan("log/lib/log.dart")

        # Assert
        self.assertIn("tool_user", plan.tested())
        self.assertNotIn("leaf", plan.analyzed())

    def test_a_test_change_tests_only_its_package(self):
        # Act
        plan = self.plan("log/test/log_test.dart")

        # Assert
        self.assertEqual(plan.tested(), ["log"])
        self.assertEqual(plan.folders(PLAN.API), [])
        self.assertEqual(plan.released(), [])
        self.assertEqual(plan.release_checked(), ["log"])

    def test_a_readme_change_runs_only_the_pub_dev_checks(self):
        # Act
        plan = self.plan("app/README.md")

        # Assert
        self.assertEqual(plan.analyzed(), [])
        self.assertEqual(plan.released(), ["app"])

    def test_an_unpublished_package_gets_no_pub_dev_check(self):
        # Act
        plan = self.plan("backend/README.md")

        # Assert
        self.assertEqual(plan.released(), [])
        self.assertEqual(plan.release_checked(), ["backend"])

    def test_an_example_change_tests_its_package_without_the_dependents(self):
        # Act
        plan = self.plan("app/example/lib/main.dart")

        # Assert
        self.assertEqual(plan.tested(), ["app"])
        self.assertEqual(plan.released(), ["app"])
        self.assertEqual(plan.folders(PLAN.API), [])

    def test_an_analyzer_plugin_reaches_only_the_analysis_of_the_others(self):
        # Act
        plan = self.plan("lint/lib/lint.dart")

        # Assert
        self.assertEqual(plan.tested(), ["app_lints", "lint"])
        self.assertIn("core", plan.analyzed())
        self.assertNotIn("core", plan.tested())
        self.assertNotIn("log", plan.analyzed())

    def test_a_workspace_root_file_reaches_every_member(self):
        # Act
        plan = self.plan("shared/pubspec.yaml")

        # Assert
        self.assertEqual(plan.folders(PLAN.API), ["shared/one", "shared/two"])
        self.assertTrue(plan.audit)

    def test_the_docs_run_the_example_job_and_no_package(self):
        # Act
        plan = self.plan("docs/index.mdx")

        # Assert
        self.assertTrue(plan.hub)
        self.assertEqual(plan.analyzed(), [])

    def test_the_markdown_files_of_the_root_run_no_package_job(self):
        # Act
        plan = self.plan("README.md", ".github/scripts/check_title.sh", "tool/dev/clone.sh")

        # Assert
        self.assertFalse(plan.full)
        self.assertFalse(plan.hub)
        self.assertEqual(plan.analyzed(), [])

    def test_the_workflow_reruns_everything(self):
        # Act
        plan = self.plan(".github/workflows/ci.yml")

        # Assert
        self.assertTrue(plan.full)
        self.assertEqual(plan.tested(), list(self.repository.packages))

    def test_an_unknown_file_reruns_everything(self):
        # Act
        plan = self.plan("Makefile")

        # Assert
        self.assertTrue(plan.full)
        self.assertIn("Makefile", plan.full_reason)

    def test_the_release_scripts_check_the_version_of_every_package(self):
        # Act
        plan = self.plan(".github/scripts/release.sh")

        # Assert
        self.assertFalse(plan.full)
        self.assertEqual(plan.release_checked(), list(self.repository.packages))
        self.assertEqual(plan.tested(), [])

    def test_no_previous_commit_reruns_everything(self):
        # Act
        plan = PLAN.plan_of(self.repository, None)

        # Assert
        self.assertTrue(plan.full)

    def test_orders_the_releases_after_their_dependencies(self):
        # Act
        order = [package.name for package in PLAN.release_order(self.repository)]

        # Assert
        self.assertLess(order.index("core"), order.index("log"))
        self.assertLess(order.index("log"), order.index("app"))
        self.assertLess(order.index("lint"), order.index("app_lints"))
        self.assertNotIn("backend", order)

    def test_needs_only_the_published_dependencies(self):
        # Act
        names = [package.name for package in PLAN.needs(self.repository, "log")]

        # Assert
        self.assertEqual(names, ["core"])

    def test_classes_the_files_of_a_package(self):
        # Arrange
        expected = {
            "lib/src/a.dart": PLAN.API,
            "pubspec.yaml": PLAN.API,
            "android/build.gradle": PLAN.API,
            "test/a_test.dart": PLAN.TESTS,
            "dart_test.yaml": PLAN.TESTS,
            "bin/main.dart": PLAN.TESTS,
            "tool/generate.dart": PLAN.TESTS,
            ".fixtures/pubspec.yaml": PLAN.TESTS,
            "example/lib/main.dart": PLAN.EXAMPLE,
            "devtools/lib/main.dart": PLAN.DEVTOOLS,
            "README.md": PLAN.DOCS,
            "CHANGELOG.md": PLAN.DOCS,
            "LICENSE": PLAN.DOCS,
            "doc/guide.md": PLAN.DOCS,
        }

        # Act
        actual = {path: PLAN.kind_of(path) for path in expected}

        # Assert
        self.assertEqual(actual, expected)


if __name__ == "__main__":
    unittest.main()
