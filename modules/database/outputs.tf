output "rds_endpoint" {
    value = aws_db_instance.main.address
}

output "redis_endpoint" {
  value = aws_elasticache_cluster.redis.cache_nodes.0.address
}

output "rds_instance_id" {
  description = "RDS instance identifier for CloudWatch dimensions"
  value = aws_db_instance.main.identifier
}

output "redis_cluster_id" {
  description = "ElastiCache cluster ID for CloudWatch dimensions"
  value = aws_elasticache_cluster.redis.cluster_id
}
