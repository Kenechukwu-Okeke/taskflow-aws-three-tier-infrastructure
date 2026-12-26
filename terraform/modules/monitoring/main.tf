locals {
  name = "${var.project_name}-${var.environment}"

  asg = { AutoScalingGroupName = var.autoscaling_group_name }
  alb = { LoadBalancer = var.alb_arn_suffix }
  tg  = { LoadBalancer = var.alb_arn_suffix, TargetGroup = var.target_group_arn_suffix }
  db  = { DBInstanceIdentifier = var.db_identifier }

  alarms = {
    no-healthy-targets = {
      description = "The load balancer has no healthy application server"
      namespace   = "AWS/ApplicationELB", metric = "HealthyHostCount", dimensions = local.tg
      statistic   = "Minimum", period = 60, periods = 1, comparison = "LessThanThreshold", threshold = 1
      missing     = "breaching"
    }
    unhealthy-targets = {
      description = "An application server is failing health checks"
      namespace   = "AWS/ApplicationELB", metric = "UnHealthyHostCount", dimensions = local.tg
      statistic   = "Maximum", period = 60, periods = 1, comparison = "GreaterThanThreshold", threshold = 0
      missing     = "notBreaching"
    }
    server-errors = {
      description = "The application is returning server errors"
      namespace   = "AWS/ApplicationELB", metric = "HTTPCode_Target_5XX_Count", dimensions = local.alb
      statistic   = "Sum", period = 300, periods = 1, comparison = "GreaterThanThreshold", threshold = 10
      missing     = "notBreaching"
    }
    slow-responses = {
      description = "Average response time is above 2 seconds"
      namespace   = "AWS/ApplicationELB", metric = "TargetResponseTime", dimensions = local.alb
      statistic   = "Average", period = 300, periods = 2, comparison = "GreaterThanThreshold", threshold = 2
      missing     = "notBreaching"
    }
    ec2-cpu-high = {
      description = "Application servers' average CPU is above 80%"
      namespace   = "AWS/EC2", metric = "CPUUtilization", dimensions = local.asg
      statistic   = "Average", period = 300, periods = 1, comparison = "GreaterThanThreshold", threshold = 80
      missing     = "notBreaching"
    }
    ec2-status-check = {
      description = "An application server failed an EC2 status check"
      namespace   = "AWS/EC2", metric = "StatusCheckFailed", dimensions = local.asg
      statistic   = "Maximum", period = 60, periods = 2, comparison = "GreaterThanThreshold", threshold = 0
      missing     = "notBreaching"
    }
    at-max-capacity = {
      description = "Auto Scaling is at its maximum size"
      namespace   = "AWS/AutoScaling", metric = "GroupInServiceInstances", dimensions = local.asg
      statistic   = "Minimum", period = 300, periods = 3, comparison = "GreaterThanOrEqualToThreshold", threshold = var.max_instances
      missing     = "notBreaching"
    }
    disk-high = {
      description = "Root disk of an application server is above 80%"
      namespace   = "CWAgent", metric = "disk_used_percent", dimensions = local.asg
      statistic   = "Maximum", period = 300, periods = 1, comparison = "GreaterThanThreshold", threshold = 80
      missing     = "notBreaching"
    }
    memory-high = {
      description = "Memory of the application servers is above 85%"
      namespace   = "CWAgent", metric = "mem_used_percent", dimensions = local.asg
      statistic   = "Average", period = 300, periods = 2, comparison = "GreaterThanThreshold", threshold = 85
      missing     = "notBreaching"
    }
    rds-cpu-high = {
      description = "Database CPU is above 80%"
      namespace   = "AWS/RDS", metric = "CPUUtilization", dimensions = local.db
      statistic   = "Average", period = 300, periods = 3, comparison = "GreaterThanThreshold", threshold = 80
      missing     = "notBreaching"
    }
    rds-storage-low = {
      description = "Database has less than 4 GB of free storage"
      namespace   = "AWS/RDS", metric = "FreeStorageSpace", dimensions = local.db
      statistic   = "Minimum", period = 300, periods = 1, comparison = "LessThanThreshold", threshold = 4294967296
      missing     = "notBreaching"
    }
  }

  # title => metrics as [namespace, metric, dimensions, statistic]
  widgets = [
    { title = "Requests", metrics = [["AWS/ApplicationELB", "RequestCount", local.alb, "Sum"]] },
    { title = "Response time (s)", metrics = [["AWS/ApplicationELB", "TargetResponseTime", local.alb, "Average"]] },
    { title = "Healthy and unhealthy targets", metrics = [["AWS/ApplicationELB", "HealthyHostCount", local.tg, "Minimum"], ["AWS/ApplicationELB", "UnHealthyHostCount", local.tg, "Maximum"]] },
    { title = "Desired and in-service instances", metrics = [["AWS/AutoScaling", "GroupDesiredCapacity", local.asg, "Maximum"], ["AWS/AutoScaling", "GroupInServiceInstances", local.asg, "Minimum"]] },
    { title = "Server CPU (%)", metrics = [["AWS/EC2", "CPUUtilization", local.asg, "Average"]] },
    { title = "Server memory and disk (%)", metrics = [["CWAgent", "mem_used_percent", local.asg, "Average"], ["CWAgent", "disk_used_percent", local.asg, "Maximum"]] },
    { title = "Database CPU (%)", metrics = [["AWS/RDS", "CPUUtilization", local.db, "Average"]] },
    { title = "Database connections", metrics = [["AWS/RDS", "DatabaseConnections", local.db, "Maximum"]] },
    { title = "Database free storage (bytes)", metrics = [["AWS/RDS", "FreeStorageSpace", local.db, "Minimum"]] },
  ]
}

data "aws_region" "current" {}

resource "aws_sns_topic" "alarms" {
  name = "${local.name}-alarms"
}

# AWS sends a confirmation link; nothing is delivered until it is clicked.
resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alarms.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}

resource "aws_cloudwatch_log_group" "this" {
  for_each = toset(["app", "nginx-access", "nginx-error", "system"])

  name              = "/${var.project_name}/${var.environment}/${each.value}"
  retention_in_days = var.log_retention_days
}

resource "aws_cloudwatch_metric_alarm" "this" {
  for_each = local.alarms

  alarm_name          = "${local.name}-${each.key}"
  alarm_description   = each.value.description
  namespace           = each.value.namespace
  metric_name         = each.value.metric
  dimensions          = each.value.dimensions
  statistic           = each.value.statistic
  period              = each.value.period
  evaluation_periods  = each.value.periods
  comparison_operator = each.value.comparison
  threshold           = each.value.threshold
  treat_missing_data  = each.value.missing
  alarm_actions       = [aws_sns_topic.alarms.arn]
  ok_actions          = [aws_sns_topic.alarms.arn]
}

resource "aws_cloudwatch_dashboard" "this" {
  dashboard_name = local.name

  dashboard_body = jsonencode({
    widgets = [for i, w in local.widgets : {
      type   = "metric"
      x      = (i % 3) * 8
      y      = floor(i / 3) * 6
      width  = 8
      height = 6
      properties = {
        title   = w.title
        region  = data.aws_region.current.region
        view    = "timeSeries"
        period  = 60
        metrics = [for m in w.metrics : concat([m[0], m[1]], flatten([for k, v in m[2] : [k, v]]), [{ stat = m[3] }])]
      }
    }]
  })
}
