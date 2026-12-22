data "aws_region" "current" {}

output "eks-cluster-name" {
  description = "name of eks cluster"
  value       = aws_eks_cluster.eks_cluster.name
}

output "vpc-cni-version" {
  description = "version of addon for vpc-cni"
  value       = data.aws_eks_addon_version.vpc-cni.version
}

output "core-dns-version" {
  description = "version of addon for core-dns"
  value       = data.aws_eks_addon_version.core-dns.version
}

output "kube-proxy-version" {
  description = "version of addon for kube-proxy"
  value       = data.aws_eks_addon_version.kube-proxy.version
}

output "ebs-csi-version" {
  description = "version of addon for ebs-csi"
  value       = data.aws_eks_addon_version.ebs-csi-driver.version
}

output "pod-identity-agent-version" {
  description = "version of addon for pod identity agent"
  value       = data.aws_eks_addon_version.pod-identity-agent.version
}

output "kubeconfig_update_command" {
  description = "Convenience command to update local kubeconfig using awscli"
  value       = "aws eks update-kubeconfig --name ${aws_eks_cluster.eks_cluster.name} --region ${data.aws_region.current.region}"
}

output "node-group-asg-name" {
  description = "Name of the Auto Scaling group behind the managed node group (used by the CPU alarm)"
  value       = aws_eks_node_group.eks_worker_node.resources[0].autoscaling_groups[0].name
}
