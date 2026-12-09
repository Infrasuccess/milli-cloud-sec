output "lab_instance_id" {
  description = "EC2 instance ID for the k3s lab; use SSM Session Manager to connect"
  value       = aws_instance.lab.id
}
