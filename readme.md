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

- git 관련 id 조회
```
# 설치
## 윈도우        
   winget install --id GitHub.cli
## 맥        
   brew install gh
# 로그인
gh auth login
---
GitHub.com
Login with a web browser
HTTPS
Authenticate Git with your GitHub credentials? (Y/n) y
One-time code (A218-9B14) copied to clipboard
Press Enter to open https://github.com/login/device in your browser... < 엔터
브라우저 가동  -> A218-9B14 복사해서 입력 -> 엔터(동의) -> 이메일 인증코드 -> 이메일 복사 -> 입력

# 최종조회
gh api repos/본인깃이름/devops_tf_k8s_ci --jq "{owner_id: .owner.id, repository_id: .id, created_at: .created_at}"
```


# 인프라 구성 실행
```
terraform -chdir=./infra init
terraform -chdir=./infra fmt
terraform -chdir=./infra validate
terraform -chdir=./infra plan
```

# 스크립트 (bat파일은 CRLF 형식 필수 체크)
- 기본 인프라구성, 최초 ecr 푸시등 행위 초기 작업, 1회성 (인프라가 변경되면 다시 진행)
```
# project.bat deploy -> deploy-all.bat 
# -> 01-infra-apply.bat       (인프라 구성)
# -> 02-image-build-push.bat  (도커 이미지 생성 -> ecr 푸시)
# -> 03-secret-sync.bat       (비번, 보안, 시크랏 관리자 세팅)
# -> 04-k8s-deploy.bat        (쿠버네티스 구성 -> CD 저장소에 위치)
project.bat deploy

# project.sh deploy -> deploy-all.sh 
# -> 01-infra-apply.sh -> 02-image-build-push.sh -> 03-secret-sync.sh -> 04-k8s-deploy.sh
chmod +x ./project.sh
./project.sh deploy
```

# ci/CD 동작 FLOW
- ci
   - devops_tf_k8s_ci의 apps의 web/was 수정/추가개발 진행
   - devops_tf_k8s_ci에서 push/pr
   - github action 작동
      - ci 서버에서 일련의 잡 처리
         - 단위테스트, 검사 일반적인 작업
         - 이미지 생성 (태그값 업데이트) 
         - oidc 인증 발급 -> ecr 로그인
         - ecr에 새로 만든 이미지 push
         - ecr에 업로드가 완료됬는지 체크
         - devops_tf_k8s_cd 원격 저장소(github)의 특정파일(kustomization.yaml) 정보 수정(업데이트)
         - 완료

- cd
   - Argo CD가 특정 주기로 특정파일(kustomization.yaml) 감시(모니터링)
   - 변화가 감지 확인
      - ecr 이미지를 기반으로 쿠버네티스의 pod를 순차 교체함 (배포)
      - 완료

- 사용자 > 새로고침 > 업데이트 사항 확인할수 있다
   - 무중단 업데이트 성립


# OIDC 관련 공급자 반복 발급시 (트레블슈팅)
```
│ Error: creating IAM OIDC Provider: operation error IAM: CreateOpenIDConnectProvider, https response error StatusCode: 409, RequestID: 473a905e-5d37-48c0-86b1-d82a2b0f5e0c, EntityAlreadyExists: An OIDC provider with the URL https://token.actions.githubusercontent.com already exists. Review the existing providers and resolve the duplicate before trying again.
│ 
│   with aws_iam_openid_connect_provider.github_actions[0],
│   on github-actions-oidc.tf line 42, in resource "aws_iam_openid_connect_provider" "github_actions":
│   42: resource "aws_iam_openid_connect_provider" "github_actions" {

오류 발생 => false로 변경후 다시 시도
```

# 최종 연동 절차
1. 인프라 구성, 이미지 배포. rds 비번 처리, 쿠버네티스 구성
   ```
      # devops_tf_k8s_ci에서 아래 명령어 진행
      project.bat deploy
   ```
2. OIDC 발급 여부 체크
   ```
   # 공급자 정보 확인
   aws iam list-open-id-connect-providers
   ---
   {                                                                                                                
      "OpenIDConnectProviderList": [
         {
               "Arn": "arn:aws:iam::827913617635:oidc-provider/token.actions.githubusercontent.com",
               "IsTrustedIdentityPropagationEnabled": false
         }
      ]
   }
   ```
3. devops_tf_k8s_c1에서 gitaction 조정 (.github/workflows/ci.yml)
   - fmt 조정
      ```
      terraform -chdir=infra fmt -recursive
      ```
   - ci 정보 세팅
      ```
      # setup-ci.bat [OWNER/REPO] [--auto-approve]
      setup-ci.bat edu2ucoc/devops_tf_k8s_ci --auto-approve

      ./setup-ci.sh edu2ucoc/devops_tf_k8s_ci --auto-approve
      ```
3. ci.yml에 등장하는 CD쪽 엑세스 관련 정보 세팅
   - vars.CD_REPOSITORY
      - https://github.com/edu2ucoc/devops_tf_k8s_ci/settings/variables/actions
      - variables > `New repository variable` 클릭
      - 입력
         ```
         CD_REPOSITORY
         ---
         specialatsd/devops_tf_k8s_cd
         ```
      

   - secrets.CD_REPOSITORY_TOKEN
      - 토큰 발급 
         ```
            GitHub 프로필
               └── Settings
                     └── Developer settings
                        └── Personal access tokens
                              └── Fine-grained tokens
                                    └── Generate new token
         ```
         - 제목, 설명, repo 지정, 만료시간
         - 퍼미션 : contents (read and write), metadata (read-only)
      - https://github.com/specialatsd/devops_tf_k8s_ci/settings/variables/actions      
      - Secrets > `New repo...`
      - 입력
            ```
            CD_REPOSITORY_TOKEN
            ---
            git.....
            ```
      - `add secret` 클릭
4. devops_tf_k8s_cd에서 gitaction 구성 (.github/workflows/validate.yml)

5. ci push 완료 후
   ```
      # ci에서는
      git rev-parse HEAD --short=12 HEAD
      ---
      8644d535a625ca19efacf8b31c4fc783f274e4d3
   ```
   ```
      # cd에서는 /k8s/overlays/dev/kustomization.yaml

      newTag:8644d535a625
   ```

   6. 중간 점검
      - pod 확인
      ```
         # 특정 네임스페이스 안에 존재하는 파드 조회
         kubectl get pods -n ai-cp2-06
      ```
      - Ingresss, ALB 주소 획득
      ```
         kubectl get ingress -n ai-cp2-06
         ---
         k8s-aicp206-publical-c9f42199e7-1735255061.ap-southeast-1.elb.amazonaws.com 
      ```

      7. devops_tf_k8s_cd에서 ArgoCD 설치
      - 설치 -> 클러스터에 ns 생성하고 -> argo cd 관련 pod 생성 배포
      ```
         # cmd
         scripts\bootstrap-cd.bat specialatsd/devops_tf_k8s_cd
         
      ```
      - pod 확인
      ```
         kubectl get pods -n argocd
         ---
         NAME                                               READY   STATUS    RESTARTS   AGE
         argocd-application-controller-0                    1/1     Running   0          107s
         argocd-applicationset-controller-8d6865b7f-kkspz   1/1     Running   0          109s
         argocd-dex-server-74bbf47cf6-q9nkd                 1/1     Running   0          108s
         argocd-notifications-controller-84798f79-8thdh     1/1     Running   0          108s
         argocd-redis-79db4b8976-48xm9                      1/1     Running   0          108s
         argocd-repo-server-5fcf7766cd-z66qn                1/1     Running   0          108s
         argocd-server-978b68fb7-m4l8s                      1/1     Running   0          108s
      ```
      - argocd 대시보드 구동 > devops_tf_k8s_cd의 접근할 수 있는 저장소 owner의 토큰 등록
         - 대시보드 구동
         ```
            # 윈도우
            scripts\open-argocd.bat
            # 맥
            ./scripts/open-argocd.sh
         ```
            - 서비스 가동 > 브라우저 자동 접속 > http라서 차단 > 고급 > localhost접속 (맨한단) 클릭
            - 로그인
               ```
               Argo CD URL      : https://localhost:8080
               Argo CD Username : admin
               Argo CD Password : jdxon-ZAN1O6DDY3
               ```
            - 토큰 등록
               - 메뉴 이동
                  ```
                  Settings
                     L Repositories
                        L CONNECT REPO
                  ```

               - Via Http/Https 선택
                  ```
                  - 입력 > connect
                  ---
                  Type
                     git
                     Repository URL
                     https://github.com/specialatsd/devops_tf_k8s_cd.git
                     Project
                     ai-cp2-06
                     Name
                     pat
                  ```
