# 목표
- CI 구성
```
- 소스 변경 > push/PR >  Github Actions 작동
- 이미지 생성 => 인증(OIDC) => AWS ECR
   - 어디서 작동? Github Actions에서 제공하는 서버에서 작동 (pem 등록등 절차 필요했음)
   - pem(ec2용) 없이 대체로 처리 -> iam 엑세스키 대응할수 잇는데 git관리 x -> OIDC 사용
---
- 테라폼을 통해 인프라 구성 완료되어야 함
```
- 기존 인프라에 CI/CD를 연계하여 devops 적용

# CI Workflow
```
개발자 개발 > Push/RP (단위 구성:기능,Task,..)
                |
                ▼
         Github Actions
            L Terraform fmt/validate/apply
            
            L web docker 이미지 빌드
            L web /health 테스트
            L was python 문법 검사   <- 단위테스트처럼 점검
            L was docker 이미지 빌드
            L was /health 테스트

            L Github OIDC방식으로 AWS 임시 인증 발급 (pem x) -> CI 끝나면 소멸

            L web 이미지 ECR Push -> 태그변경 -> 상태변화 -> CD작동트리거
            L was 이미지 ECR Push -> 태그변경 -> 상태변화 -> CD작동트리거
            
            L ecr 이미지 등록 최종 확인
```

# 구조
```
|   .gitignore
|   project.bat
|   project.sh
|   readme.md
|   setup-ci.bat
|   setup-ci.sh
|   validate-ci.bat
|   validate-ci.sh
|   
+---.github
|   \---workflows
|           deploy.yml
|           
+---apps
|   +---was
|   |       app.py
|   |       Dockerfile
|   |       requirements.txt
|   |       
|   \---web
|           Dockerfile
|           index.html
|           nginx.conf
|           
+---infra
|   |   .terraform.lock.hcl
|   |   01_versions.tf
|   |   02_variables.tf
|   |   03_locals.tf
|   |   04_providers.tf
|   |   05_vpc.tf
|   |   06_iam.tf
|   |   07_logging.tf
|   |   08_eks.tf
|   |   09_security.tf
|   |   10_ecr.tf
|   |   11_rds.tf
|   |   12_output.tf
|   |   terraform.tfstate
|   |   terraform.tfstate.backup
|   |   terraform.tfvars
|                                   
\---scripts
    +---ci
    |   |   verify_ci_config.py
    |   |   
    |   +---linux
    |   |       configure-github-variables.sh
    |   |       infra-apply.sh
    |   |       setup-all.sh
    |   |       validate.sh
    |   |       verify-github.sh
    |   |       
    |   \---windows
    |           configure-github-variables.bat
    |           infra-apply.bat
    |           setup-all.bat
    |           validate.bat
    |           verify-github.bat
    |           
    +---deploy
    |   +---linux
    |   |       01-infra-apply.sh
    |   |       02-image-build-push.sh
    |   |       03-secret-sync.sh
    |   |       04-k8s-deploy.sh
    |   |       deploy-all.sh
    |   |       
    |   \---windows
    |           01-infra-apply.bat
    |           02-image-build-push.bat
    |           03-secret-sync.bat
    |           04-k8s-deploy.bat
    |           deploy-all.bat
    |           
    +---ops
    |   +---linux
    |   |       destroy.sh
    |   |       status.sh
    |   |       
    |   \---windows
    |           destroy.bat
    |           status.bat
    |           
    \---setup
        \---windows
                setup-windows-eks.ps1
```

# 세팅
## OIDC 처리 (AWS 인증 절차 변경)
- 절차
   - 기존 : iam access key or pem 활용
   - 변경 : `OIDC`
      - OpenID Connect 
      - OAuth 2.0을 기반으로 만든 사용자 인증(Authentication) 프로토콜
      - workflow
         - Github Action에서 ECR에 Push할때, 단기적 AWS 자격인증 발급받아서 로그인 수행 (만료 시간 존재)
      - 정리 (인증)
         - 로컬 PC(개발 PC) : IAM Access key 사용
         - Github action   : OIDC 사용
- workflow
```
   Github Actions
      |
      |   <- OIDC Token 발급
      |
   Github OIDC Provider
      |
      |  <- sts:AssumeRoleWithWebIdentity
      |
   Github Actions CI IAM Role
      |
      |  <- ECR Push 권한 획득 (접근 성공)
      |
   WEB ECR/WAS ECR Push
```

- 인프라 구성 추가 (OIDC)
```
L infra
   L github-actions-oidc.tf
```

# 인프라 구성 실행
```
terraform -chdir=./devops_tf_k8s_ci/infra init
terraform -chdir=./devops_tf_k8s_ci/infra fmt
terraform -chdir=./devops_tf_k8s_ci/infra validate
terraform -chdir=./devops_tf_k8s_ci/infra plan
```