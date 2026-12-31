import importlib.util
import pathlib
import unittest

SPEC = importlib.util.spec_from_file_location("flake_rate", pathlib.Path(__file__).with_name("flake_rate.py"))
FLAKE_RATE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(FLAKE_RATE)


class FlakyJobsTest(unittest.TestCase):
    def test_a_job_that_failed_and_passed_on_one_commit_is_flaky(self):
        # Arrange
        results = {"Test (fiber_app)": {"a": ["failure", "success"], "b": ["success"], "c": ["success"]}}

        # Act
        flaky = FLAKE_RATE.flaky_jobs(results, 2)

        # Assert
        self.assertEqual(len(flaky), 1)
        self.assertEqual(flaky[0]["flaky"], 1)
        self.assertEqual(flaky[0]["commits"], 3)
        self.assertAlmostEqual(flaky[0]["rate"], 100 / 3)
        self.assertEqual(flaky[0]["shas"], ["a"])

    def test_a_job_that_only_failed_on_a_commit_is_broken_not_flaky(self):
        # Arrange
        results = {"Test (fiber_log)": {"a": ["failure", "failure"], "b": ["success"]}}

        # Act
        flaky = FLAKE_RATE.flaky_jobs(results, 2)

        # Assert
        self.assertEqual(flaky, [])

    def test_a_job_under_the_threshold_is_left_out(self):
        # Arrange
        commits = {str(index): ["success"] for index in range(99)}
        commits["flip"] = ["failure", "success"]
        results = {"Test (fiber_json)": commits}

        # Act
        flaky = FLAKE_RATE.flaky_jobs(results, 2)

        # Assert
        self.assertEqual(flaky, [])

    def test_the_most_flaky_job_comes_first(self):
        # Arrange
        results = {
            "Test (fiber_env)": {"a": ["failure", "success"], "b": ["success"]},
            "Test (fiber_app)": {"a": ["failure", "success"]},
        }

        # Act
        flaky = FLAKE_RATE.flaky_jobs(results, 2)

        # Assert
        self.assertEqual([job["job"] for job in flaky], ["Test (fiber_app)", "Test (fiber_env)"])

    def test_the_report_links_an_example_commit(self):
        # Arrange
        flaky = [{"job": "Test (fiber_app)", "rate": 50.0, "flaky": 1, "commits": 2, "shas": ["0123456789abcdef"]}]

        # Act
        body = FLAKE_RATE.report(flaky, "owner/repository", 15, 2)

        # Assert
        self.assertIn(FLAKE_RATE.MARKER, body)
        self.assertIn("| Test (fiber_app) | 50.0% | 1 of 2 | [01234567](https://github.com/owner/repository/commit/0123456789abcdef) |", body)


if __name__ == "__main__":
    unittest.main()
