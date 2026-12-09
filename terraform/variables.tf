# This file defines inputs for the AWS lab, networking, EC2, budget, and schedule.
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "milli-cloud-sec"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "devsec"
}

variable "owner" {
  description = "Owner tag"
  type        = string
  default     = "Security Lab"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.40.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for public subnet"
  type        = string
  default     = "10.40.1.0/24"
}

variable "instance_type" {
  description = "EC2 instance type for the single-node Kubernetes lab"
  type        = string
  default     = "t3.medium"
}

variable "k3s_version" {
  description = "Pinned K3s release installed on the lab instance"
  type        = string
  default     = "v1.35.11+k3s1"
}

variable "dvwa_image" {
  description = "Container image used for the intentionally vulnerable DVWA lab"
  type        = string
  default     = "vulnerables/web-dvwa:latest"
}

variable "key_name" {
  description = "Legacy input; SSH key pairs are not used by the SSM-managed lab"
  type        = string
  default     = null
}

variable "allowed_ingress_cidr" {
  description = "Legacy input; the lab security group has no inbound rules"
  type        = string
  default     = "108.239.113.218/32"
}

variable "enable_ssh" {
  description = "Legacy input; SSH is disabled and instance access uses SSM"
  type        = bool
  default     = false
}

variable "budget_limit_usd" {
  description = "Monthly AWS budget in USD"
  type        = string
  default     = "15"
}

variable "notification_email" {
  description = "Email for budget alerts"
  type        = string
  sensitive   = true
}

variable "start_cron_utc" {
  description = "Start schedule (UTC) for the lab instance"
  type        = string
  default     = "cron(0 12 ? * MON-FRI *)"
}

variable "stop_cron_utc" {
  description = "Stop schedule (UTC) for the lab instance"
  type        = string
  default     = "cron(0 18 ? * MON-FRI *)"
}

