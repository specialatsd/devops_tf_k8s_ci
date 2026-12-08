FROM python:3.14.0-slim

# 환경변수
# PYTHON DONT WRITE BYTECOD : import 처리할 때 캐시파일(.pyc) 생성 말아라
# import 처리하면 바이트 코드로 변환되서 제공되는데 파일로 저장 x
# PYTHON UN BUFFERED : 파이썬의 표준 출력 및 오류를 버퍼링 하지 말고 즉시 출력하라
# 파이썬 기반 Docker 기반 컨테이너 구성시 권장 설정임
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1

WORKDIR /app

COPY requirements.txt .

RUN pip install --no-cache-dir --upgrade -r requirements.txt

COPY app.py .

# 포트
EXPOSE 8000
# 서버 가동 => 컴포즈에서 처리
CMD [ "uvicorn", "app:app", "--host", "0.0.0.0", "--port", "8000" ]