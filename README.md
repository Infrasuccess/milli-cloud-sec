# milli-cloud-sec

An AWS lab for learning cloud, container, Kubernetes, IAM, detection, and governance controls.

## Lab architecture

- One Red Hat Enterprise Linux 9 EC2 instance runs single-node k3s.
- Docker Engine is available for building images; k3s runs workloads with containerd.
- DVWA runs in a Kubernetes namespace behind a `ClusterIP` service. It has no public ingress.
- The instance has no inbound security-group rules. Use AWS Systems Manager Session Manager instead of SSH.
- Kubernetes API audit logging and Kubernetes Secret encryption are enabled.
- Multi-region CloudTrail management events are stored in an encrypted, private S3 bucket with 90-day expiration.
- GuardDuty findings are sent to the configured notification email through EventBridge and SNS.
- EventBridge starts the lab Monday–Friday at 12:00 UTC and stops it at 18:00 UTC on the same weekdays. This gives five 6-hour lab windows and does not leave the Friday session running over the weekend.

This is a cost-conscious **single-node learning cluster**, not a highly available production design. The default instance is `t3.medium` (2 vCPU, 4 GiB) to leave room for k3s and the lab workload.

## Access the lab

1. Review `terraform plan` before applying. The migration reuses the existing scanner instance address as the k3s host, replaces it to run the new bootstrap, and removes the old standalone target instance.
2. Apply from `milli-cloud-sec/terraform` with a valid `notification_email`.
3. Confirm the SNS subscription email sent by AWS.
4. Start an SSM shell:

   ```bash
   aws ssm start-session \
     --target "$(terraform -chdir=terraform output -raw lab_instance_id)"
   ```

5. In that session, inspect the cluster and privately port-forward DVWA:

   ```bash
   sudo k3s kubectl get nodes
   sudo k3s kubectl port-forward -n lab-vulnerable svc/dvwa 8080:80
   ```

   To view DVWA from your workstation, open a second terminal and start an SSM port-forward to instance port `8080`:

   ```bash
   aws ssm start-session \
     --target "$(terraform -chdir=terraform output -raw lab_instance_id)" \
     --document-name AWS-StartPortForwardingSession \
     --parameters '{"portNumber":["8080"],"localPortNumber":["8080"]}'
   ```

   Browse to `http://localhost:8080`. No inbound web or SSH port is exposed in the security group.

## Cost and lifecycle

- `budget_limit_usd` defaults to `$15`; AWS Budgets sends alerts but does not stop or cap spending.
- The default schedule runs about 130 EC2 hours in an average month. EC2 and public IPv4 costs accrue while the instance runs; its encrypted 20-GB EBS volume and CloudTrail storage remain billable when it is stopped.
- GuardDuty usage, the customer-managed KMS key for encrypted security notifications, RHEL pricing, data transfer, and other account activity can affect the total. Check the AWS Pricing Calculator and your bill before relying on the budget.
- For longer breaks, use the destroy workflow after reviewing its plan. Destroying the lab also deletes this lab's CloudTrail archive; the separate Terraform state backend is not part of this configuration.
- Inspect the Terraform plan for existing `terraform.tfvars` overrides before applying; they can take precedence over the documented defaults.

## Security integrations

The repository and AWS account were connected to Aikido outside this Terraform configuration. Confirm their connection status and scan results in Aikido. The k3s agent, in-cluster image scanning, and Aikido CI gates are not configured here. CI currently validates configuration but performs no security scanning.

AWS monitoring is separate from CSPM: CloudTrail provides management-event audit records, while GuardDuty detects supported threats and sends findings to email. The Kubernetes audit log stays on the instance; export/centralize it before using the lab for longer-lived audit requirements.

The GitHub deployment workflows still use their existing credential setup. Move those workflows to a repository-scoped GitHub OIDC role before treating CI deployment identity as production-grade.

## CI/CD

- Pull requests and pushes to `main` run Terraform formatting/validation, Kubernetes manifest checks, and bootstrap shell syntax checks without AWS credentials.
- Aikido repository scanning is managed through its existing GitHub integration; no Aikido scan-based CI or deployment gate is configured here.
- Apply and destroy are manual workflows, share a concurrency lock, and display a Terraform plan before proceeding. If required reviewers are configured for the `devsec` environment, approval happens before the job generates its plan, not after plan review.

## Terraform layout

- `terraform/network.tf`, `security_groups.tf`: isolated VPC and no-inbound host security group
- `terraform/ec2.tf`, `user_data_lab.sh.tpl`: RHEL 9 k3s host and bootstrap
- `kubernetes/dvwa.yaml`: bounded, namespaced, non-public vulnerable workload
- `terraform/iam.tf`: SSM instance role and scheduled start/stop permissions
- `terraform/scheduler.tf`: weekday lab schedule
- `terraform/cloudtrail.tf`: encrypted S3 audit archive and CloudTrail
- `terraform/guardduty.tf`: GuardDuty and email notifications
- `terraform/budget.tf`: monthly budget alerts
- `terraform/backend.tf`: S3 remote state and DynamoDB locking
