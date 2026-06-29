terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # backend "s3" {
  #   bucket       = "myapp-terraform-state-YOUR_ACCOUNT_ID"
  #   key          = "production/terraform.tfstate"
  #   region       = "eu-west-2"
  #   use_lockfile = true
  #   encrypt      = true
  # }
}

provider "aws" {
  region = var.aws_region
}

module "networking" {
  source      = "./modules/networking"
  environment = var.environment
  aws_region  = var.aws_region
  vpc_cidr    = var.vpc_cidr
}

module "security" {
  source      = "./modules/security"
  environment = var.environment
  vpc_id      = module.networking.vpc_id
  your_ip     = var.your_ip
}

module "database" {
  source              = "./modules/database"
  environment         = var.environment
  db_name             = var.db_name
  db_username         = var.db_username
  db_password         = var.db_password
  private_subnet_a_id = module.networking.private_subnet_a_id
  private_subnet_b_id = module.networking.private_subnet_b_id
  rds_sg_id           = module.security.rds_sg_id
  redis_sg_id         = module.security.redis_sg_id
}

module "compute" {
  source           = "./modules/compute"
  environment      = var.environment
  instance_type    = var.instance_type
  vpc_id           = module.networking.vpc_id
  public_subnet_id = module.networking.public_subnet_id
  public_subnet_b_id = module.networking.public_subnet_b_id 
  ec2_sg_id        = module.security.ec2_sg_id
  alb_sg_id        = module.security.alb_sg_id
  db_endpoint      = module.database.rds_endpoint
  redis_endpoint   = module.database.redis_endpoint
  db_name          = var.db_name
  db_username      = var.db_username
  db_password      = var.db_password
  domain_name      = var.domain_name
  s3_bucket_name   = var.s3_bucket_name
}

module "monitoring" {
  source = "./modules/monitoring"

  environment      = var.environment
  alert_email      = var.alert_email
  alb_arn_suffix   = module.compute.alb_arn_suffix
  ec2_instance_id  = module.compute.ec2_instance_id
  rds_instance_id  = module.database.rds_instance_id
  redis_cluster_id = module.database.redis_cluster_id
}