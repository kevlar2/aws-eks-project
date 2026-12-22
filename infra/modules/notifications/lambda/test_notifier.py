"""Local tests for the notifier. Run from this directory: python3 -m unittest -v"""
import json
import unittest

import notifier


def sns_event(message: str) -> dict:
    return {"Records": [{"Sns": {"Message": message}}]}


class NotifierTests(unittest.TestCase):
    def test_deploy_event(self):
        msg = json.dumps({
            "event": "deploy",
            "version": "v0.1.4",
            "sha": "e7db7e93ab5c1f0d",
            "actor": "someone",
            "run": "https://example.invalid/run/1",
        })
        out = notifier.handler(sns_event(msg), None)
        self.assertEqual(out, {"processed": 1})
        summary = notifier._summarise(msg)
        self.assertEqual(summary["kind"], "deploy")
        self.assertEqual(summary["sha"], "e7db7e9")
        self.assertEqual(summary["version"], "v0.1.4")

    def test_cloudwatch_alarm(self):
        msg = json.dumps({
            "AlarmName": "x-nodes-cpu-high",
            "NewStateValue": "ALARM",
            "NewStateReason": "Threshold Crossed",
        })
        summary = notifier._summarise(msg)
        self.assertEqual(summary["kind"], "alarm")
        self.assertEqual(summary["state"], "ALARM")

    def test_budget_text(self):
        msg = "AWS Budget Notification December 22, 2026\nBudget Name: x-monthly-cost\n"
        self.assertEqual(notifier._summarise(msg)["kind"], "budget")

    def test_unknown_json_and_plain_text(self):
        self.assertEqual(notifier._summarise('{"foo": 1}')["kind"], "unknown")
        self.assertEqual(notifier._summarise('[1, 2]')["kind"], "unknown")
        self.assertEqual(notifier._summarise("hello")["kind"], "raw")

    def test_multiple_records_and_empty_event(self):
        event = {"Records": [
            {"Sns": {"Message": '{"event": "deploy"}'}},
            {"Sns": {"Message": "plain"}},
        ]}
        self.assertEqual(notifier.handler(event, None), {"processed": 2})
        self.assertEqual(notifier.handler({}, None), {"processed": 0})


if __name__ == "__main__":
    unittest.main()
