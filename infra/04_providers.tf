# 공급자
# 리전 정보만 기재, 변수를 통해서 세팅도 가능
provider "aws" {
  region = var.aws_region
  # 공통 태그 적용 -> 기본 태그로 적용하겠다 -> 리소스에 기본 반영됨
  default_tags {
    tags = local.common_tags
  }
}

