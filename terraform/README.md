# Terraform Infrastructure as Code (`terraform/`)

Structured AWS IaC for deploying the full AI-Datacenter platform:
- `modules/network/` — VPC, public/private subnets, NAT gateways, VPC endpoints (S3, ECR).
- `modules/eks/` — EKS cluster, IRSA, NVIDIA GPU Operator, and **Karpenter** GPU NodePools (scale-to-zero on demand).
- `modules/registry-storage/` — **ECR** repositories + **S3** model artifact bucket + IAM roles/policies.
- `modules/ai-platform/` — Helm deployments for `agentgateway`, `llm-d`, `vLLM`, and KEDA scale-to-zero triggers.
- `modules/ai-observability/` — Helm deployments for AI tracing (Langfuse/Phoenix), guardrails, Prometheus/Grafana, and DCGM.
- `environments/dev/` — Composition root for the dev/lab AWS cluster.
