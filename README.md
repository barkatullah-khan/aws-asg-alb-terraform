# AWS Auto Scaling Group with ALB (Lab 10)

This project uses **Terraform** to deploy a highly available web architecture on AWS.

## Features
- **Application Load Balancer (ALB):** Single entry point for web traffic.
- **Auto Scaling Group (ASG):** Maintains 2-4 instances across multiple Availability Zones.
- **Security:** EC2 instances are restricted to only allow traffic from the ALB.
- **Infrastructure as Code:** Fully automated deployment and destruction.

## How to use
1. Initialize: `terraform init`
2. Deploy: `terraform apply`
3. Cleanup: `terraform destroy`