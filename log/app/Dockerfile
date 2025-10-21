# 로그 생성 애플리케이션 Dockerfile

FROM python:3.11-slim

# 작업 디렉토리 설정
WORKDIR /app

# 의존성 파일 복사
COPY requirements.txt .

# 의존성 설치 (표준 라이브러리만 사용하므로 선택사항)
RUN pip install --no-cache-dir -r requirements.txt || true

# 애플리케이션 파일 복사
COPY log_generator.py .

# 로그 디렉토리 생성
RUN mkdir -p /var/log/app

# 환경 변수 설정
ENV LOG_DIR=/var/log/app
ENV LOG_LEVEL=INFO
ENV LOG_INTERVAL=1
ENV LOG_FORMAT=text
ENV PYTHONUNBUFFERED=1

# 실행 권한 부여
RUN chmod +x log_generator.py

# 컨테이너 시작 시 실행
CMD ["python", "-u", "log_generator.py"]

