# 1. Provider Configuration
provider "aws" {
  region = "us-east-1" 
}

# 2. DATA SOURCE: Automatically find the latest Amazon Linux 2 AMI
data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

# 3. Data source for Default VPC and Subnets
data "aws_vpc" "default" { default = true }
data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# 4. Security Group for the Load Balancer (Public Access)
resource "aws_security_group" "alb_sg" {
  name        = "alb-sg-lab10"
  description = "Allow public HTTP traffic"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] 
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# 5. Security Group for ASG Instances (RESTRICTED ACCESS)
# LAB TASK: Accessible ONLY from the Load Balancer
resource "aws_security_group" "asg_sg" {
  name        = "asg-sg-lab10"
  description = "Allow traffic ONLY from ALB"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# 6. Application Load Balancer
resource "aws_lb" "lab10_alb" {
  name               = "lab10-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]
  subnets            = data.aws_subnets.default.ids
}

# 7. Target Group for ASG
resource "aws_lb_target_group" "lab10_tg" {
  name     = "lab10-target-group"
  port     = 80
  protocol = "HTTP"
  vpc_id   = data.aws_vpc.default.id
}

# 8. ALB Listener
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.lab10_alb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.lab10_tg.arn
  }
}


# 9. Launch Template (Updated to t3.micro for Free Tier compatibility)
resource "aws_launch_template" "lab10_lt" {
  name_prefix   = "lab10-v3-" # Changed name to force a fresh update
  image_id      = data.aws_ami.amazon_linux_2.id 
  instance_type = "t3.micro"  # Updated from t2.micro to t3.micro

  vpc_security_group_ids = [aws_security_group.asg_sg.id]

  user_data = base64encode(<<-EOF
              #!/bin/bash
              yum update -y
              yum install -y httpd
              systemctl start httpd
              systemctl enable httpd
              echo "<h1>Lab 10: ASG instance is running behind ALB</h1>" > /var/www/html/index.html
              EOF
  )
}

# 10. Auto Scaling Group
resource "aws_autoscaling_group" "lab10_asg" {
  desired_capacity    = 2
  max_size            = 4
  min_size            = 1
  vpc_zone_identifier = data.aws_subnets.default.ids
  target_group_arns   = [aws_lb_target_group.lab10_tg.arn]

  launch_template {
    id      = aws_launch_template.lab10_lt.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "Lab10-ASG-Instance"
    propagate_at_launch = true
  }
}

# 11. Output the ALB DNS Name
output "alb_dns_name" {
  value       = aws_lb.lab10_alb.dns_name
  description = "Access the app here"
}