output "ec2_public_ip" {
  description = "Public IP of the EC2 app server"
  value       = module.compute.ec2_public_ip
}

output "rds_endpoint" {
  description = "RDS PostgreSQL connection endpoint"
  value       = module.database.rds_endpoint
}

output "redis_endpoint" {
  description = "ElastiCache Redis endpoint"
  value       = module.database.redis_endpoint
}

output "vpc_id" {
  description = "VPC ID"
  value       = module.networking.vpc_id
}

output "alb_dns_name" {
  description = "ALB DNS name — use this to access your app"
  value       = module.compute.alb_dns_name
}

output "alb_zone_id" {
  description = "ALB hosted zone ID — needed for Route 53 alias record"
  value       = module.compute.alb_zone_id
}

output "db_password" {
  description = "Database password"
  value       = var.db_password
  sensitive   = true
}
