locals {
  ecs_dims = ["ClusterName", aws_ecs_cluster.main.name, "ServiceName", aws_ecs_service.app.name]
  alb_dims = ["LoadBalancer", aws_lb.app.arn_suffix]

  # П'ять графіків за умовою лабораторної 2 і шостий - навантаження на базу (порівняння кешу).
  widgets = [
    {
      title = "Кількість екземплярів"
      stat  = "Average"
      metrics = [
        concat(["ECS/ContainerInsights", "DesiredTaskCount"], local.ecs_dims, [{ label = "бажана" }]),
        concat(["ECS/ContainerInsights", "RunningTaskCount"], local.ecs_dims, [{ label = "фактична" }]),
      ]
      lines = []
    },
    {
      title   = "Завантаження процесора, %"
      stat    = "Average"
      metrics = [concat(["AWS/ECS", "CPUUtilization"], local.ecs_dims, [{ label = "CPU" }])]
      lines = [
        { label = "ціль масштабування", value = var.cpu_target },
        { label = "поріг сповіщення", value = var.cpu_alarm_threshold },
      ]
    },
    {
      title   = "Запити за хвилину"
      stat    = "Sum"
      metrics = [concat(["AWS/ApplicationELB", "RequestCount"], local.alb_dims, [{ label = "запити" }])]
      lines   = []
    },
    {
      title   = "Латентність p95, с"
      stat    = "p95"
      metrics = [concat(["AWS/ApplicationELB", "TargetResponseTime"], local.alb_dims, [{ label = "p95" }])]
      lines   = []
    },
    {
      title   = "Відповіді 5xx"
      stat    = "Sum"
      metrics = [concat(["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count"], local.alb_dims, [{ label = "5xx" }])]
      lines   = []
    },
    {
      title   = "База: процесор, %"
      stat    = "Average"
      metrics = [["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", aws_db_instance.main.identifier, { label = "CPU бази" }]]
      lines   = []
    },
  ]
}

resource "aws_cloudwatch_dashboard" "app" {
  dashboard_name = var.project_name

  dashboard_body = jsonencode({
    widgets = [for i, w in local.widgets : {
      type   = "metric"
      x      = (i % 2) * 12
      y      = floor(i / 2) * 6
      width  = 12
      height = 6
      properties = {
        title       = w.title
        region      = var.aws_region
        view        = "timeSeries"
        stat        = w.stat
        period      = 60
        metrics     = w.metrics
        yAxis       = { left = { min = 0 } }
        annotations = { horizontal = w.lines }
      }
    }]
  })
}
