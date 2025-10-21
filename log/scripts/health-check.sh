#!/bin/bash

# 로그 수집 및 분석 시스템 헬스 체크 스크립트

echo "============================================"
echo "  시스템 헬스 체크"
echo "============================================"
echo ""

# 색상 코드
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 서비스 체크 함수
check_service() {
    local name=$1
    local url=$2
    local expected=$3
    
    echo -n "🔍 $name ... "
    
    response=$(curl -s -w "%{http_code}" -o /dev/null "$url" 2>/dev/null || echo "000")
    
    if [[ "$response" == "$expected" ]] || [[ "$response" == "200" ]]; then
        echo -e "${GREEN}✓ OK${NC} (HTTP $response)"
        return 0
    else
        echo -e "${RED}✗ FAILED${NC} (HTTP $response)"
        return 1
    fi
}

# 컨테이너 상태 체크
echo "📦 Docker 컨테이너 상태:"
echo ""
docker-compose ps
echo ""

# 개별 서비스 헬스 체크
echo "🏥 서비스 헬스 체크:"
echo ""

total=0
passed=0

# Elasticsearch
check_service "Elasticsearch" "http://localhost:9200/_cluster/health" "200"
total=$((total + 1))
[ $? -eq 0 ] && passed=$((passed + 1))

# Kibana
check_service "Kibana" "http://localhost:5601/api/status" "200"
total=$((total + 1))
[ $? -eq 0 ] && passed=$((passed + 1))

# Logstash
check_service "Logstash" "http://localhost:9600" "200"
total=$((total + 1))
[ $? -eq 0 ] && passed=$((passed + 1))

# Prometheus
check_service "Prometheus" "http://localhost:9090/-/healthy" "200"
total=$((total + 1))
[ $? -eq 0 ] && passed=$((passed + 1))

# Grafana
check_service "Grafana" "http://localhost:3000/api/health" "200"
total=$((total + 1))
[ $? -eq 0 ] && passed=$((passed + 1))

# AlertManager
check_service "AlertManager" "http://localhost:9093/-/healthy" "200"
total=$((total + 1))
[ $? -eq 0 ] && passed=$((passed + 1))

echo ""
echo "============================================"

# 결과 요약
if [ $passed -eq $total ]; then
    echo -e "${GREEN}✓ 모든 서비스가 정상입니다 ($passed/$total)${NC}"
elif [ $passed -gt 0 ]; then
    echo -e "${YELLOW}⚠️  일부 서비스에 문제가 있습니다 ($passed/$total)${NC}"
else
    echo -e "${RED}✗ 모든 서비스에 문제가 있습니다 (0/$total)${NC}"
fi

# 상세 정보
echo ""
echo "📊 상세 정보:"
echo ""

# Elasticsearch 클러스터 상태
echo "🔍 Elasticsearch 클러스터:"
cluster_health=$(curl -s http://localhost:9200/_cluster/health 2>/dev/null | python3 -m json.tool 2>/dev/null || echo "{}")
echo "$cluster_health" | grep -E "status|number_of_nodes|active_shards" || echo "  정보를 가져올 수 없습니다."
echo ""

# Logstash 통계
echo "📊 Logstash 통계:"
logstash_stats=$(curl -s http://localhost:9600/_node/stats/pipelines 2>/dev/null | python3 -m json.tool 2>/dev/null || echo "{}")
echo "$logstash_stats" | grep -E "events" | head -5 || echo "  정보를 가져올 수 없습니다."
echo ""

# 프로메테우스 타겟
echo "🎯 Prometheus 타겟:"
targets=$(curl -s http://localhost:9090/api/v1/targets 2>/dev/null | python3 -m json.tool 2>/dev/null || echo "{}")
echo "$targets" | grep -E "\"health\"" | head -10 || echo "  정보를 가져올 수 없습니다."
echo ""

# 디스크 사용량
echo "💾 디스크 사용량:"
df -h . | awk 'NR==1 || NR==2'
echo ""

# 메모리 사용량
if command -v free &> /dev/null; then
    echo "🧠 메모리 사용량:"
    free -h | grep -E "Mem|Swap"
    echo ""
fi

# Docker 볼륨 크기
echo "📦 Docker 볼륨 크기:"
docker system df -v | grep "log-analysis-system" | head -10 || echo "  정보를 가져올 수 없습니다."
echo ""

echo "============================================"
echo ""
echo "💡 팁:"
echo "  - 로그 확인: docker-compose logs -f [service-name]"
echo "  - 서비스 재시작: docker-compose restart [service-name]"
echo "  - 전체 재시작: ./scripts/stop.sh && ./scripts/start.sh"
echo ""
echo "============================================"

# 종료 코드 반환
if [ $passed -eq $total ]; then
    exit 0
else
    exit 1
fi

