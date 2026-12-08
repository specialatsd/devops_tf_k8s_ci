# ───────────────────────────
# EKS 정보
# ───────────────────────────
output "aws_region" {
    value = var.aws_region
}
output "cluster_name" {
  value = aws_eks_cluster.main.name
}
output "cluster_endpoint" {
  value = aws_eks_cluster.main.endpoint
}
output "kubeconfig_command" {
  value = "aws eks update-kubeconfig --region ${var.aws_region} --name ${aws_eks_cluster.main.name}"
}

# ───────────────────────────
# ECR 정보
# ───────────────────────────
output "web_ecr_repository_url" {
  value = aws_ecr_repository.web.repository_url
}

output "was_ecr_repository_url" {
  value = aws_ecr_repository.was.repository_url
}

# ───────────────────────────
# RDS 정보
# ───────────────────────────

output "rds_endpoint" {
  value = aws_db_instance.mysql.address
}

output "rds_port" {
    value = aws_db_instance.mysql.port
}

output "rds_db_name" {
  value = var.db_name
}

output "rds_master_secret_arn" {
  value = aws_db_instance.mysql.master_user_secret[0].secret_arn
  # 민감 정보이므로 -> 숨김
  sensitive = true # 마스킹 기능
  # terraform output rds_admin_secret_arn
}