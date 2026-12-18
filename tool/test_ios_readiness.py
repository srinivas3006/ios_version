import io
import json
import unittest
import urllib.error
from contextlib import redirect_stderr, redirect_stdout
from email.message import Message
from unittest.mock import patch

import ios_readiness as readiness


class Response:
    status = 200

    def __init__(self, content_type="application/json", app_id="ABCDE12345.com.vaaradhi.vaaradhi"):
        self.headers = Message()
        self.headers["Content-Type"] = content_type
        self.body = json.dumps({"applinks": {"details": [{
            "appIDs": [app_id],
            "components": [{"/": route} for route in readiness.ROUTES],
        }]}}).encode()

    def read(self, limit):
        return self.body[:limit]

    def __enter__(self):
        return self

    def __exit__(self, *_):
        pass


class ReadinessTests(unittest.TestCase):
    def test_personal_signing_cannot_replace_distribution_entitlements(self):
        project = (readiness.ROOT / "ios/Runner.xcodeproj/project.pbxproj").read_text()
        debug = (readiness.ROOT / "ios/Flutter/Debug.xcconfig").read_text()
        changed = project.replace("CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;",
                                  'CODE_SIGN_ENTITLEMENTS = "$(VAARADHI_DEBUG_ENTITLEMENTS)";')
        with self.assertRaisesRegex(ValueError, "Wrong entitlements"):
            readiness.validate_signing(changed, debug)
        with self.assertRaisesRegex(ValueError, "Debug must default"):
            readiness.validate_signing(project, "")

    def test_runner_identity_drift_fails(self):
        project = (readiness.ROOT / "ios/Runner.xcodeproj/project.pbxproj").read_text()
        changed = project.replace(f"PRODUCT_BUNDLE_IDENTIFIER = {readiness.BUNDLE};",
                                  "PRODUCT_BUNDLE_IDENTIFIER = invalid.example;", 1)
        with self.assertRaisesRegex(ValueError, "Wrong Runner ID"):
            readiness.validate_signing(changed, "")

    def test_mismatched_firebase_project_fails_without_printing_key(self):
        with patch.object(readiness.json, "loads", return_value={"project_info": {"project_id": "wrong"}}):
            with self.assertRaisesRegex(ValueError, "^Firebase project mismatch: PROJECT_ID$"):
                readiness.validate_local()

    def test_local_configuration(self):
        with redirect_stdout(io.StringIO()):
            template = readiness.validate_local()
        self.assertIn("applinks", template)

    def test_checks_both_hosts_and_expected_application(self):
        with patch.object(readiness.urllib.request, "build_opener") as build:
            build.return_value.open.side_effect = [Response(), Response()]
            with redirect_stdout(io.StringIO()):
                readiness.check_live("ABCDE12345")
            calls = build.return_value.open.call_args_list
            self.assertEqual([call.args[0] for call in calls], [
                f"https://{host}/.well-known/apple-app-site-association" for host in readiness.HOSTS])

    def test_html_fallback_is_rejected(self):
        self.assert_invalid_response(Response(content_type="text/html"), "application/json")

    def test_placeholder_application_is_rejected(self):
        self.assert_invalid_response(Response(app_id="TEAM_ID.com.vaaradhi.vaaradhi"), "application identifier")

    def test_another_teams_application_is_rejected(self):
        self.assert_invalid_response(Response(app_id="ZZZZZ12345.com.vaaradhi.vaaradhi"), "does not match")

    def test_redirects_are_not_followed(self):
        handler = readiness.NoRedirect()
        self.assertIsNone(handler.redirect_request(None, None, 301, "Moved", {}, "https://example.com"))

    def test_another_teams_routes_cannot_validate_this_app(self):
        response = Response()
        data = json.loads(response.body)
        correct_app = data["applinks"]["details"][0]
        other_app = {"appIDs": ["ZZZZZ12345.com.vaaradhi.vaaradhi"],
                     "components": correct_app["components"]}
        correct_app["components"] = []
        data["applinks"]["details"].append(other_app)
        response.body = json.dumps(data).encode()
        self.assert_invalid_response(response, "missing expected content routes")

    def test_output_outside_workspace_is_rejected_before_writing(self):
        with patch("sys.argv", ["ios_readiness.py", "--app-id-prefix", "ABCDE12345",
                                "--output-dir", "../outside"]), \
                redirect_stdout(io.StringIO()), redirect_stderr(io.StringIO()), \
                patch.object(readiness.Path, "write_text") as write:
            self.assertEqual(readiness.main(), 1)
            write.assert_not_called()

    def assert_invalid_response(self, response, message):
        with patch.object(readiness.urllib.request, "build_opener") as build:
            build.return_value.open.side_effect = [response, response]
            with self.assertRaisesRegex(ValueError, message), redirect_stdout(io.StringIO()):
                readiness.check_live("ABCDE12345")


if __name__ == "__main__":
    unittest.main()
