resource "aws_instance" "lab" {
  ami                         = data.aws_ami.rhel.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.lab_sg.id]
  iam_instance_profile        = aws_iam_instance_profile.ec2_ssm_profile.name
  associate_public_ip_address = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  volume_tags = {
    Name = "${var.project_name}-${var.environment}-k3s-root"
    Role = "kubernetes-lab"
  }

  user_data_replace_on_change = true
  user_data = templatefile("${path.module}/user_data_lab.sh.tpl", {
    aws_region  = var.aws_region
    k3s_version = var.k3s_version
    dvwa_manifest = templatefile("${path.module}/../kubernetes/dvwa.yaml", {
      dvwa_image = var.dvwa_image
    })
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-k3s-lab"
    Role = "kubernetes-lab"
  }
}

moved {
  from = aws_instance.scanner
  to   = aws_instance.lab
}
