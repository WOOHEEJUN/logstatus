#!/bin/bash

# 로그 수집 및 분석 시스템 초기 설정 스크립트

set -e

echo "============================================"
echo "  로그 수집 및 분석 시스템 초기 설정"
echo "============================================"

# 환경 변수 파일 생성
if [ ! -f .env ]; then
    echo "📄 .env 파일 생성 중..."
    cp .env.example .env
    echo "✓ .env 파일 생성 완료"
else
    echo "✓ .env 파일이 이미 존재합니다."
fi

# 디렉토리 구조 확인
echo ""
echo "📁 디렉토리 구조 확인 중..."

directories=(
    "logs"
    "elasticsearch/config"
    "elasticsearch/templates"
    "kibana/config"
    "kibana/dashboards"
    "logstash/config"
    "logstash/pipeline"
    "prometheus"
    "grafana/config"
    "grafana/provisioning/datasources"
    "grafana/provisioning/dashboards"
    "alertmanager"
    "app"
    "scripts"
)

for dir in "${directories[@]}"; do
    if [ ! -d "$dir" ]; then
        mkdir -p "$dir"
        echo "  ✓ 생성: $dir"
    else
        echo "  ✓ 존재: $dir"
    fi
done

# 로그 디렉토리 권한 설정
echo ""
echo "🔒 권한 설정 중..."
chmod 777 logs
chmod +x scripts/*.sh 2>/dev/null || true
echo "✓ 권한 설정 완료"

# Elasticsearch 인덱스 템플릿 적용 (시스템 시작 후 실행)
cat > scripts/apply-templates.sh << 'EOF'
#!/bin/bash
echo "📊 Elasticsearch 인덱스 템플릿 적용 중..."

# Elasticsearch가 준비될 때까지 대기
until curl -s http://localhost:9200/_cluster/health > /dev/null; do
    echo "  Elasticsearch 대기 중..."
    sleep 5
done

# 인덱스 템플릿 적용
curl -X PUT "http://localhost:9200/_index_template/logs" \
    -H 'Content-Type: application/json' \
    -d @elasticsearch/templates/log-template.json

echo "✓ 인덱스 템플릿 적용 완료"
EOF

chmod +x scripts/apply-templates.sh

# 설정 파일 검증
echo ""
echo "✅ 설정 파일 검증 중..."

required_files=(
    "docker-compose.yml"
    "logstash/config/logstash.yml"
    "logstash/pipeline/logstash.conf"
    "elasticsearch/config/elasticsearch.yml"
    "kibana/config/kibana.yml"
    "prometheus/prometheus.yml"
    "prometheus/alerts.yml"
    "grafana/provisioning/datasources/datasource.yml"
    "alertmanager/config.yml"
    "app/log_generator.py"
    "app/Dockerfile"
)

missing_files=()
for file in "${required_files[@]}"; do
    if [ ! -f "$file" ]; then
        missing_files+=("$file")
        echo "  ❌ 누락: $file"
    else
        echo "  ✓ 확인: $file"
    fi
done

if [ ${#missing_files[@]} -gt 0 ]; then
    echo ""
    echo "⚠️  일부 필수 파일이 누락되었습니다:"
    printf '  - %s\n' "${missing_files[@]}"
    exit 1
fi

# 시스템 요구사항 확인
echo ""
echo "🖥️  시스템 요구사항 확인..."

# Docker 버전
docker_version=$(docker version --format '{{.Server.Version}}' 2>/dev/null || echo "N/A")
echo "  Docker 버전: $docker_version"

# Docker Compose 버전
compose_version=$(docker-compose version --short 2>/dev/null || echo "N/A")
echo "  Docker Compose 버전: $compose_version"

# 사용 가능한 메모리
if command -v free &> /dev/null; then
    available_mem=$(free -g | awk '/^Mem:/{print $2}')
    echo "  사용 가능한 메모리: ${available_mem}GB"
    if [ "$available_mem" -lt 8 ]; then
        echo "  ⚠️  권장 메모리: 8GB 이상"
    fi
fi

# 사용 가능한 디스크 공간
available_disk=$(df -BG . | awk 'NR==2 {print $4}' | sed 's/G//')
echo "  사용 가능한 디스크: ${available_disk}GB"
if [ "$available_disk" -lt 20 ]; then
    echo "  ⚠️  권장 디스크 공간: 20GB 이상"
fi

echo ""
echo "============================================"
echo "  초기 설정 완료!"
echo "============================================"
echo ""
echo "📋 다음 단계:"
echo ""
echo "  1. .env 파일을 열어 필요한 설정을 수정하세요"
echo "     - Slack Webhook URL"
echo "     - Email SMTP 설정"
echo ""
echo "  2. 시스템을 시작하세요:"
echo "     ./scripts/start.sh"
echo ""
echo "  3. 시스템 시작 후 인덱스 템플릿을 적용하세요:"
echo "     ./scripts/apply-templates.sh"
echo ""
echo "============================================"

