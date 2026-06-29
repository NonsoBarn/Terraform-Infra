output "instance_id" {
  description = "ID of the EC2 app server instance"
  value = aws_instance.app.id
}

output "ec2_instance_id" {
  description = "EC2 instance ID (alias for monitoring module)"
  value = aws_instance.app.id
}

output "alb_arn_suffix" {
  description = "ALB ARN suffix for CloudWatch dimensions"
  value = aws_lb.main.arn_suffix
}

output "ec2_public_ip" {
  description = "Public IP of the EC2 app server"
  value = aws_instance.app.public_ip
}

output "alb_dns_name" {
  description = "DNS name of the ALB"
  value = aws_lb.main.dns_name
}

output "alb_zone_id" {
  description = "Zone ID of the ALB"
  value = aws_lb.main.zone_id
}

output "secret_arn" {
  description = "ARN of the DB password secret"
  value       = aws_secretsmanager_secret.db_password.arn
}

output "app_secrets_arn" {
  description = "ARN of the full app secrets"
  value       = aws_secretsmanager_secret.app_secrets.arn
}

output "s3_bucket_name" {
  description = "Name of the uploads S3 bucket"
  value       = aws_s3_bucket.uploads.id
}

output "s3_bucket_arn" {
  description = "ARN of the uploads S3 bucket"
  value       = aws_s3_bucket.uploads.arn
}