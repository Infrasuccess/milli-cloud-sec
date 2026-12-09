#!/usr/bin/env bash
set -euo pipefail

exec > >(tee /var/log/user-data.log | logger -t user-data -s 2>/dev/console) 2>&1

dnf update -y
dnf install -y container-selinux curl dnf-plugins-core
dnf install -y https://s3.${aws_region}.amazonaws.com/amazon-ssm-${aws_region}/latest/linux_amd64/amazon-ssm-agent.rpm
dnf config-manager --add-repo https://download.docker.com/linux/rhel/docker-ce.repo
dnf install -y docker-ce docker-ce-cli docker-buildx-plugin docker-compose-plugin containerd.io

systemctl enable --now amazon-ssm-agent
systemctl enable --now docker

install -d -m 0700 /etc/rancher/k3s /var/log/k3s /opt/milli-cloud-sec
cat >/etc/rancher/k3s/audit-policy.yaml <<'POLICY'
apiVersion: audit.k8s.io/v1
kind: Policy
rules:
  - level: Metadata
POLICY

cat >/etc/rancher/k3s/config.yaml <<'CONFIG'
secrets-encryption: true
write-kubeconfig-mode: "0600"
disable:
  - traefik
kube-apiserver-arg:
  - audit-policy-file=/etc/rancher/k3s/audit-policy.yaml
  - audit-log-path=/var/log/k3s/audit.log
  - audit-log-maxage=14
  - audit-log-maxbackup=3
  - audit-log-maxsize=100
CONFIG

cat >/opt/milli-cloud-sec/dvwa.yaml <<'DVWA_MANIFEST'
${dvwa_manifest}
DVWA_MANIFEST

curl -fsSL https://get.k3s.io -o /tmp/install-k3s.sh
INSTALL_K3S_VERSION="${k3s_version}" sh /tmp/install-k3s.sh server --config /etc/rancher/k3s/config.yaml

for _ in $(seq 1 60); do
  if /usr/local/bin/kubectl get nodes >/dev/null 2>&1; then
    break
  fi
  sleep 5
done

/usr/local/bin/kubectl get nodes >/dev/null
/usr/local/bin/kubectl apply -f /opt/milli-cloud-sec/dvwa.yaml
/usr/local/bin/kubectl rollout status deployment/dvwa -n lab-vulnerable --timeout=300s
