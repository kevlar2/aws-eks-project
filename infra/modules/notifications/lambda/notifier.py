"""SNS-triggered notifier.

Turns the three kinds of message that reach the events topic into one
structured log line each:

  * deploy events published by the image workflow (JSON, "event": "deploy")
  * CloudWatch alarm state changes (JSON with "AlarmName")
  * AWS Budgets notifications (plain text)

Anything else is logged as "unknown" rather than dropped. To push these to
Slack or Teams, replace the print in handler() with a call to a webhook whose
URL comes from a secret.
"""
import json


def _summarise(message: str) -> dict:
    try:
        body = json.loads(message)
    except (TypeError, ValueError):
        if isinstance(message, str) and "AWS Budget" in message:
            return {"kind": "budget", "text": message.strip()[:500]}
        return {"kind": "raw", "text": str(message)[:500]}

    if not isinstance(body, dict):
        return {"kind": "unknown", "body": body}

    if "AlarmName" in body:
        return {
            "kind": "alarm",
            "name": body["AlarmName"],
            "state": body.get("NewStateValue"),
            "reason": body.get("NewStateReason"),
        }

    if body.get("event") == "deploy":
        return {
            "kind": "deploy",
            "version": body.get("version"),
            "sha": str(body.get("sha", ""))[:7],
            "actor": body.get("actor"),
            "run": body.get("run"),
        }

    return {"kind": "unknown", "body": body}


def handler(event, _context):
    results = []
    for record in event.get("Records", []):
        summary = _summarise(record["Sns"]["Message"])
        print(json.dumps(summary))
        results.append(summary)
    return {"processed": len(results)}
