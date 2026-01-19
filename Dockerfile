# =============================================================
# Python + React 통합 Dockerfile (Single Container Strategy)
# -------------------------------------------------------------
# 이 Dockerfile은 프론트엔드(React)와 백엔드(Python FastAPI)를 
# 하나의 도커 이미지로 빌드하고 통합하여 배포하는 방식을 설명합니다.
#
# [ 빌드 및 통합 과정 (Build & Integration Flow) ]
# 1. 환경 설정: Python 베이스 이미지에 Node.js를 추가로 설치합니다.
# 2. 백엔드 준비: api/requirements.txt를 설치하여 Python 환경을 구성합니다.
# 3. 프론트엔드 빌드: 
#    - Node.js/pnpm을 사용해 frontend/ 소스코드를 빌드합니다.
#    - 빌드 결과물(HTML/JS/CSS)은 frontend/dist 폴더에 생성됩니다.
#    - 빌드 후에는 불필요한 Node.js 의존성을 제거하여 이미지 크기를 줄입니다.
# 4. 통합 서빙 (Integration):
#    - 컨테이너가 실행되면 Python FastAPI(api.main.py)가 구동됩니다.
#    - FastAPI는 '/api' 요청은 직접 처리하고, 나머지 요청은 빌드된 
#      'frontend/dist' 정적 파일들을 서빙하도록 코드로 연결되어 있습니다.
# =============================================================

# 문법 버전 선언
# syntax=docker/dockerfile:1

# 1. 베이스 이미지 선택 (Python Backend Base)
# - Python 3.13.9 slim 버전을 사용하여 기본 OS 용량을 최소화
FROM python:3.13.9-slim-bookworm

# 2. 작업 디렉토리 설정
WORKDIR /code

# 3. 소스 코드 전체 복사
# - .dockerignore에 정의된 파일 제외하고 모두 복사
COPY . .

# 4. 백엔드(Python) 의존성 설치
RUN pip install --no-cache-dir --upgrade pip>=25.3
RUN pip install --no-cache-dir --upgrade -r api/requirements.txt

# 5. 프론트엔드 빌드 환경 구성 (Node.js & pnpm)
# - React 앱 빌드를 위해 일시적으로 Node.js와 pnpm을 설치합니다.
RUN apt-get update \
    && apt-get install -y curl \
    && curl -fsSL https://deb.nodesource.com/setup_22.x | bash - \
    && apt-get install -y nodejs \
    && npm install -g pnpm@10.6.0 \
    && node --version \
    && pnpm --version

# 6. 프론트엔드(React) 빌드 실행
# - frontend 폴더로 이동하여 패키지 설치 및 빌드(build)를 수행합니다.
# - 결과물: /code/frontend/dist (정적 리소스)
# - 최적화: 빌드 직후 node_modules 등 런타임에 필요 없는 파일 삭제
WORKDIR /code/frontend
RUN pnpm install --frozen-lockfile=false \
    && pnpm build \
    && rm -rf node_modules \
    && rm -rf /root/.local/share/pnpm \
    && rm -rf /root/.pnpm-store

# 7. 보안 및 이미지 정리
# - 빌드 도구 설치 시 포함된 불필요한 시스템 패키지 제거
RUN apt-get purge -y krb5-user libkrb5-3 libkrb5support0 libgssapi-krb5-2

# 8. 작업 디렉토리 복귀
WORKDIR /code

# 9. 서비스 포트 노출
EXPOSE 8080

# 10. 통합 애플리케이션 실행
# - Uvicorn Worker를 사용하는 Gunicorn 서버 구동
# - 이 프로세스가 API 요청 처리 및 프론트엔드 정적 파일 서빙을 동시에 담당
CMD ["gunicorn", "-k", "uvicorn.workers.UvicornWorker", "api.main:app", "--bind", "0.0.0.0:8080"]
