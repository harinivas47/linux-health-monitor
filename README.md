# Linux Server Health Monitoring & Alerting System

A lightweight Bash-based monitoring tool that checks CPU, memory, disk usage,
and failed SSH login attempts on a Linux server, logs the results, and sends
real-time alerts to Slack when thresholds are breached.

## Features
- Monitors CPU, memory, and disk usage against configurable thresholds
- Detects suspicious activity via failed SSH login attempt counts
- Logs every check with timestamps for auditing
- Sends real-time Slack alerts via Incoming Webhooks
- Runs on a schedule via cron (every 5 minutes)
- Log rotation configured via logrotate to prevent unbounded log growth

## Project Structure

