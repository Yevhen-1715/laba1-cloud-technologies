# Redis створюється лише при cache_enabled = true: він платний.

locals {
  cache_environment = var.cache_enabled ? [
    { name = "CACHE_ENABLED", value = "true" },
    { name = "CACHE_TTL_SECONDS", value = tostring(var.cache_ttl_seconds) },
    { name = "REDIS_HOST", value = aws_elasticache_cluster.redis[0].cache_nodes[0].address },
  ] : []
}

resource "aws_security_group" "redis" {
  count = var.cache_enabled ? 1 : 0

  name        = "${var.project_name}-redis-sg"
  description = "Redis only from application security group"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Redis from app SG"
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }

  tags = {
    Name = "${var.project_name}-redis-sg"
  }
}

resource "aws_elasticache_subnet_group" "main" {
  count = var.cache_enabled ? 1 : 0

  name       = "${var.project_name}-redis-subnets"
  subnet_ids = aws_subnet.private[*].id
}

resource "aws_elasticache_cluster" "redis" {
  count = var.cache_enabled ? 1 : 0

  cluster_id         = "${var.project_name}-redis"
  engine             = "redis"
  engine_version     = "7.1"
  node_type          = "cache.t4g.micro"
  num_cache_nodes    = 1
  port               = 6379
  subnet_group_name  = aws_elasticache_subnet_group.main[0].name
  security_group_ids = [aws_security_group.redis[0].id]
}
