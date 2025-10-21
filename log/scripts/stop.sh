#!/bin/bash

# 로그 수집 및 분석 시스템 종료 스크립트

set -e

echo "============================================"
echo "  로그 수집 및 분석 시스템 종료"
echo "============================================"

# 옵션 확인
REMOVE_VOLUMES=false
if [ "$1" == "--volumes" ] || [ "$1" == "-v" ]; then
    REMOVE_VOLUMES=true
fi

# 컨테이너 종료
echo "🛑 서비스 종료 중..."
if [ "$REMOVE_VOLUMES" = true ]; then
    docker-compose down -v
    echo "✓ 서비스 종료 및 볼륨 삭제 완료"
else
    docker-compose down
    echo "✓ 서비스 종료 완료 (볼륨은 유지됨)"
    echo ""
    echo "💡 볼륨까지 삭제하려면: ./scripts/stop.sh --volumes"
fi

echo ""
echo "============================================"
echo "  시스템 종료 완료"
echo "============================================"

