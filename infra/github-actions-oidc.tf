# ───────────────────────────
# OIDC 관련 -> 보안 관리 이슈 x
# 토큰 발행(발급 기관->신뢰 (발급 기관에 대한 설정))
# ───────────────────────────

# 조회, 어떤 사용자가 사용중/실행중 조회
data "aws_caller_identity" "current" {}
# AWS 영역 구분값 조회
data "aws_partition" "current" {}

# 출력
output "aws_caller_identity" {
  # 82....35 : 루트 계정의 ID
  value = data.aws_caller_identity.current.account_id
}
output "aws_partition" {
  # "aws"
  value = data.aws_partition.current.partition
}

# 위의값 기준으로 OIDC 발급하는 공급자의 arn 생성
locals {
  github_actions_oidc_provider_arn = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/token.actions.githubusercontent.com"
}

# 

output "github_actions_oidc_provider_arn" {
  # "aws"
  value = local.github_actions_oidc_provider_arn
}