# AI-Datacenter AWS Dev Environment (Skeleton)
# This composition root wires together the 5 core platform modules.
# Fill in provider/backend blocks and module implementations in Phase 4.

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.30"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.13"
    }
  }
}

# module "network" {
#   source = "../../modules/network"
# }
#
# module "registry_storage" {
#   source = "../../modules/registry-storage"
# }
#
# module "eks" {
#   source = "../../modules/eks"
# }
#
# module "ai_platform" {
#   source = "../../modules/ai-platform"
# }
#
# module "ai_observability" {
#   source = "../../modules/ai-observability"
# }
