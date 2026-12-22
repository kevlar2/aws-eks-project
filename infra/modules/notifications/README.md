# notifications

One SNS topic that collects deploy events, CloudWatch alarms and budget alerts, with a Lambda that logs each one in a consistent shape and an optional email subscription.

```
CI deploy event ──┐
CPU alarm ────────┼──► SNS topic ──┬──► Lambda notifier ──► CloudWatch Logs
Cost budget ──────┘                └──► Email (optional)
```

## What it creates

- SNS topic and topic policy (lets CloudWatch and Budgets publish)
- Email subscription, only when `alert_email` is set
- Lambda (`python3.12`) and its role, subscribed to the topic, logs kept `log_retention_days`
- CloudWatch alarm: average node CPU above `cpu_threshold_percent` for two 5-minute periods
- Monthly cost budget (`monthly_budget_usd`): alerts at 80% and 100% of actual spend and 100% of forecast

## Inputs

| Name | Default | Notes |
|---|---|---|
| `node_group_asg_name` | required | From the EKS module |
| `alert_email` | `""` | Supplied from the `ALERT_EMAIL` secret; empty skips the subscription. Confirm the email SNS sends |
| `cpu_threshold_percent` | `80` | |
| `monthly_budget_usd` | `10` | |
| `budget_cost_tag_value` | `null` | Null budgets the whole account. To scope it, activate the `Project` cost allocation tag in Billing first |

Plus the standard tagging inputs (`project_name`, `environment`, `component`, `cost_center`, `application_name`).

## Note: the CPU alarm overlaps with Alertmanager on purpose

Alertmanager will also alert on high node CPU. That looks like duplication, but it is an intentional extra safety net: this alarm runs in CloudWatch, outside the cluster, so it still fires if Prometheus or Alertmanager are down. An extra alert is cheap; a missing one is not.

## Test the Lambda locally

```bash
cd lambda && python3 -m unittest -v
```
