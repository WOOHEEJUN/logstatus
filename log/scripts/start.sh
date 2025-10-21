#!/bin/bash

# 로그 수집 및 분석 시스템 시작 스크립트

# 스크립트가 실행되는 디렉토리의 부모 디렉토리(프로젝트 루트)로 이동
cd "$(dirname "$0")"/..

set -e

echo "============================================"
echo "  로그 수집 및 분석 시스템 시작"
echo "============================================"

# 환경 변수 파일 확인
if [ ! -f .env ]; then
    echo "⚠️  .env 파일이 없습니다. .env.example을 복사합니다."
    cp .env.example .env
    echo "✓ .env 파일 생성 완료"
    echo "⚠️  필요한 설정을 수정해주세요 (Slack Webhook, Email 등)"
fi

# Docker 및 Docker Compose 확인
if ! command -v docker &> /dev/null; then
    echo "❌ Docker가 설치되어 있지 않습니다."
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose가 설치되어 있지 않습니다."
    exit 1
fi

echo "✓ Docker 및 Docker Compose 확인 완료"

# 로그 디렉토리 생성
echo ""
echo "📁 로그 디렉토리 생성 중..."
mkdir -p logs
chmod 777 logs
echo "✓ 로그 디렉토리 생성 완료"

# 기존 컨테이너 정리 (선택사항)
read -p "기존 컨테이너를 정리하시겠습니까? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "🧹 기존 컨테이너 정리 중..."
    docker-compose down -v
    echo "✓ 정리 완료"
fi

# Docker Compose 빌드
echo ""
echo "🔨 Docker 이미지 빌드 중..."
docker-compose build --no-cache log-generator
echo "✓ 빌드 완료"

# Docker Compose 시작
echo ""
echo "🚀 서비스 시작 중..."
docker-compose up -d

# 컨테이너 상태 확인
echo ""
echo "⏳ 컨테이너 시작 대기 중... (30초)"
sleep 30

echo ""
echo "📊 컨테이너 상태 확인..."
docker-compose ps

# 헬스 체크
echo ""
echo "🏥 서비스 헬스 체크..."

check_service() {
    local service=$1
    local url=$2
    local max_attempts=30
    local attempt=1
    
    echo -n "  $service 확인 중..."
    
    while [ $attempt -le $max_attempts ]; do
        if curl -s -f "$url" > /dev/null 2>&1; then
            echo " ✓ OK"
            return 0
        fi
        sleep 2
        attempt=$((attempt + 1))
    done
    
    echo " ❌ FAILED"
    return 1
}

check_service "Elasticsearch" "http://localhost:9200/_cluster/health"
check_service "Kibana" "http://localhost:5601/api/status"
check_service "Prometheus" "http://localhost:9090/-/healthy"
check_service "Grafana" "http://localhost:3000/api/health"

echo ""
echo "============================================"
echo "  시스템 시작 완료!"
echo "============================================"
echo ""
echo "📌 서비스 접속 정보:"
echo ""
echo "  • Kibana:         http://localhost:5601"
echo "  • Grafana:        http://localhost:3000 (admin/admin)"
echo "  • Prometheus:     http://localhost:9090"
echo "  • Elasticsearch:  http://localhost:9200"
echo "  • AlertManager:   http://localhost:9093"
echo ""
echo "📝 로그 확인:"
echo "  docker-compose logs -f [service-name]"
echo ""
echo "🛑 시스템 종료:"
echo "  ./scripts/stop.sh"
echo ""
echo "============================================"

