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
  
  # IAM Role에서 사용가능한 repo 주소(github)/브런치를 지정(소유자, 저장소, 브런치)
  # 해당 정보가 일치할때 처리되도록 설정
  github_actions_ci_subject = "repo:${var.github_owner}@${var.github_owner_id}/${var.github_ci_repository}@${var.github_ci_repository_id}:ref:refs/heads/${var.github_ci_branch}"
}



output "github_actions_oidc_provider_arn" {
  # "aws"
  value = local.github_actions_oidc_provider_arn
}

output "github_actions_ci_subject" {
  # "AWS"
  value = local.github_actions_ci_subject
}

# ───────────────────────────
# OIDC Provider 생성 -> ... -> IAM Role 연결 -> Github Actions에 대한 권한 부여
# ───────────────────────────
resource "aws_iam_openid_connect_provider" "github_actions" {
  # 세팅값에 의해서 설정여부 동적 구성하게 -> 1회 발급 후는 비발급되게 처리
  # 변수 = 조건 ? (참일 때 값) : (거짓일 때 값)
  # 파이썬 : 변수 = (참일 때 값) if 조건 else (거짓일 때 값)
  count = var.enable_github_actions_ci && var.create_github_oidc_provider ? 1 : 0
  url = "https://token.actions.githubusercontent.com" # 발급처 주소
  client_id_list = ["sts.amazonaws.com"]
  tags = {
    Name = "${local.cluster_name}-gihub-actions-oidc"
  }
}

data "aws_iam_policy_document" "github_actions_ci_assume" {
  count = var.enable_github_actions_ci ? 1 : 0

  statement {
    sid     = "GitHubActionsAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.github_actions_oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = [local.github_actions_ci_subject]
    }
  }
}

# ───────────────────────────
# 
# ───────────────────────────