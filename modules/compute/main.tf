data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

resource "aws_key_pair" "deployer" {
  key_name   = "${var.environment}-deployer-key"
  public_key = file("~/.ssh/id_rsa.pub")

  tags = {
    Name        = "${var.environment}-deployer-key"
    Environment = var.environment
  }
}

# ─────────────────────────────────────────
# IAM ROLE FOR EC2
# ─────────────────────────────────────────

# The role itself — defines who can assume it
resource "aws_iam_role" "ec2" {
  name = "${var.environment}-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name        = "${var.environment}-ec2-role"
    Environment = var.environment
  }
}

# Policy — defines what the role is allowed to do
resource "aws_iam_role_policy" "ec2_secrets" {
  name = "${var.environment}-ec2-secrets-policy"
  role = aws_iam_role.ec2.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = [
          aws_secretsmanager_secret.db_password.arn,
          aws_secretsmanager_secret.app_secrets.arn
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:DeleteObject",
          "s3:HeadObject"
        ]
        Resource = "${aws_s3_bucket.uploads.arn}/*"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = aws_s3_bucket.uploads.arn
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "*"
      }
    ]
  })
}

# Instance profile — the wrapper that lets EC2 use a role
resource "aws_iam_instance_profile" "ec2" {
  name = "${var.environment}-ec2-profile"
  role = aws_iam_role.ec2.name
}

# ─────────────────────────────────────────
# SECRETS MANAGER
# ─────────────────────────────────────────

resource "aws_secretsmanager_secret" "db_password" {
  name        = "${var.environment}/myapp/db-password"
  description = "RDS PostgreSQL master password"

  tags = {
    Name        = "${var.environment}-db-password"
    Environment = var.environment
  }
}

resource "aws_secretsmanager_secret_version" "db_password" {
  secret_id = aws_secretsmanager_secret.db_password.id

  secret_string = jsonencode({
    password = var.db_password
    username = var.db_username
    host     = var.db_endpoint
    dbname   = var.db_name
  })
}

# ─────────────────────────────────────────
# APP SECRETS — all application env vars
# ─────────────────────────────────────────

resource "aws_secretsmanager_secret" "app_secrets" {
  name        = "${var.environment}/myapp/app-secrets"
  description = "All application environment variables"

  tags = {
    Name        = "${var.environment}-app-secrets"
    Environment = var.environment
  }
}

resource "aws_secretsmanager_secret_version" "app_secrets" {
  secret_id = aws_secretsmanager_secret.app_secrets.id

  secret_string = jsonencode({
    NODE_ENV = "production"
    PORT     = "3000"

    DB_HOST     = var.db_endpoint
    DB_PORT     = "5432"
    DB_USERNAME = var.db_username
    DB_PASSWORD = var.db_password
    DB_NAME     = var.db_name

    REDIS_HOST = var.redis_endpoint
    REDIS_PORT = "6379"

    JWT_SECRET                   = "REPLACE_ME"
    JWT_ACCESS_TOKEN_EXPIRATION  = "15m"
    JWT_REFRESH_TOKEN_SECRET     = "REPLACE_ME"
    JWT_REFRESH_TOKEN_EXPIRATION = "7d"

    STORAGE_PROVIDER  = "aws"
    AWS_REGION        = "eu-west-2"
    AWS_S3_BUCKET     = var.s3_bucket_name
    AWS_S3_PUBLIC_URL = "https://${var.s3_bucket_name}.s3.eu-west-2.amazonaws.com"

    DEFAULT_EMAIL_PROVIDER = "sendgrid"
    SENDGRID_API_KEY       = "REPLACE_ME"
    SENDGRID_FROM_EMAIL    = "REPLACE_ME"
    SENDGRID_FROM_NAME     = "Food Delivery App"

    TWILIO_ACCOUNT_SID  = "REPLACE_ME"
    TWILIO_AUTH_TOKEN   = "REPLACE_ME"
    TWILIO_PHONE_NUMBER = "REPLACE_ME"

    PAYSTACK_SECRET_KEY     = "REPLACE_ME"
    PAYSTACK_PUBLIC_KEY     = "REPLACE_ME"
    PAYSTACK_WEBHOOK_SECRET = "REPLACE_ME"
    PAYSTACK_CURRENCY       = "NGN"
  })

  # Terraform creates the initial shape; update real values in the console
  # without Terraform reverting them on the next apply.
  lifecycle {
    ignore_changes = [secret_string]
  }
}

# ─────────────────────────────────────────
# S3 BUCKET — file uploads
# ─────────────────────────────────────────

resource "aws_s3_bucket" "uploads" {
  bucket = var.s3_bucket_name

  tags = {
    Name        = var.s3_bucket_name
    Environment = var.environment
  }
}

resource "aws_s3_bucket_versioning" "uploads" {
  bucket = aws_s3_bucket.uploads.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "uploads" {
  bucket = aws_s3_bucket.uploads.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_cors_configuration" "uploads" {
  bucket = aws_s3_bucket.uploads.id

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["GET", "PUT", "POST"]
    allowed_origins = ["*"]
    max_age_seconds = 3000
  }
}

resource "aws_instance" "app" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = var.public_subnet_id
  vpc_security_group_ids = [var.ec2_sg_id]
  key_name               = aws_key_pair.deployer.key_name
  iam_instance_profile   = aws_iam_instance_profile.ec2.name

  user_data = <<-EOF
  #!/bin/bash
  apt-get update -y
  apt-get install -y nodejs npm

  # ─────────────────────────────────────────
  # ENVIRONMENT VARIABLES
  # ─────────────────────────────────────────
  cat >> /etc/environment << 'ENVFILE'
  AWS_REGION="eu-west-2"
  SECRET_NAME="${var.environment}/myapp/app-secrets"
  REDIS_HOST="${var.redis_endpoint}"
  ENVFILE

  # ─────────────────────────────────────────
  # CLOUDWATCH AGENT
  # ─────────────────────────────────────────
  wget https://s3.amazonaws.com/amazoncloudwatch-agent/ubuntu/amd64/latest/amazon-cloudwatch-agent.deb
  dpkg -i amazon-cloudwatch-agent.deb

  cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json << 'CWCONFIG'
  {
    "logs": {
      "logs_collected": {
        "files": {
          "collect_list": [
            {
              "file_path": "/home/ubuntu/.pm2/logs/app-out.log",
              "log_group_name": "/myapp/${var.environment}/application",
              "log_stream_name": "{instance_id}/stdout"
            },
            {
              "file_path": "/home/ubuntu/.pm2/logs/app-error.log",
              "log_group_name": "/myapp/${var.environment}/application",
              "log_stream_name": "{instance_id}/stderr"
            }
          ]
        }
      }
    }
  }
  CWCONFIG

  /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
    -a fetch-config \
    -m ec2 \
    -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json \
    -s

  # ─────────────────────────────────────────
  # PM2
  # ─────────────────────────────────────────
  npm install -g pm2

  mkdir -p /home/ubuntu/app
  chown ubuntu:ubuntu /home/ubuntu/app

  pm2 startup systemd -u ubuntu --hp /home/ubuntu
  systemctl enable pm2-ubuntu
EOF

  tags = {
    Name        = "${var.environment}-app-server"
    Environment = var.environment
  }
}

resource "aws_lb" "main" {
  name               = "${var.environment}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.alb_sg_id]
  subnets            = [var.public_subnet_id, var.public_subnet_b_id ]

  enable_deletion_protection = false

  tags = {
    Name        = "${var.environment}-alb"
    Environment = var.environment
  }
}

resource "aws_lb_target_group" "app" {
  name     = "${var.environment}-app-tg"
  port     = 3000
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    unhealthy_threshold = 3
    timeout             = 5
    interval            = 30
    path                = "/api/v1/health" 
    matcher             = "200"
  }

  tags = {
    Name        = "${var.environment}-app-tg"
    Environment = var.environment
  }
}

resource "aws_lb_target_group_attachment" "app" {
  target_group_arn = aws_lb_target_group.app.arn
  target_id        = aws_instance.app.id
  port             = 3000
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}



