# ───────────────────────────
# 우선순위 설정 변수값
# ───────────────────────────

aws_region   = "ap-southeast-1"
environment  = "dev"
project_name = "ai-cp2-06-eks-auto"

# OIDC 관련
github_owner_id         = "351485928"        # 보안유지
github_ci_repository_id = "1488028874"       # 보안유지
github_owner            = "specialatsd"      # 깃 소유주
github_ci_repository    = "devops_tf_k8s_ci" # 저장소명
github_ci_branch        = "main"             # 대상 브런치

# 발급한 값을 상태 관리 1회 발급이후 발급 요청하면 오류가 남(공급자)
create_github_oidc_provider = false # 1회 발급하면, false 수정함
enable_github_actions_ci    = true