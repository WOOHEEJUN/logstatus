#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
로그 생성기 애플리케이션
다양한 로그 레벨과 패턴의 로그를 생성하여 파일에 기록합니다.
"""

import os
import sys
import time
import random
import logging
import json
from datetime import datetime
from logging.handlers import RotatingFileHandler

# 환경 변수 설정
LOG_DIR = os.getenv('LOG_DIR', '/var/log/app')
LOG_LEVEL = os.getenv('LOG_LEVEL', 'INFO')
LOG_INTERVAL = int(os.getenv('LOG_INTERVAL', '1'))
LOG_FORMAT = os.getenv('LOG_FORMAT', 'text')  # text or json

# 로그 디렉토리 생성
os.makedirs(LOG_DIR, exist_ok=True)

# 서비스 이름 목록
SERVICES = [
    'auth-service',
    'user-service',
    'order-service',
    'payment-service',
    'notification-service',
    'api-gateway',
    'database-service'
]

# 로그 메시지 템플릿
LOG_MESSAGES = {
    'INFO': [
        "사용자 로그인 성공: user_id={}",
        "API 요청 처리 완료: endpoint={}, response_time={}ms",
        "데이터베이스 연결 성공",
        "캐시 히트: key={}, ttl={}s",
        "배치 작업 시작: job_id={}",
        "서비스 상태 확인 완료",
        "설정 파일 로드 완료",
        "메시지 큐 연결 성공",
        "세션 생성: session_id={}",
        "트랜잭션 커밋 성공: tx_id={}"
    ],
    'WARN': [
        "응답 시간 지연: {}ms (임계값: 2000ms)",
        "재시도 횟수 증가: endpoint={}, retry_count={}",
        "캐시 미스: key={}",
        "연결 풀 사용률 높음: {}%",
        "메모리 사용률 증가: {}%",
        "디스크 사용량 경고: {}%",
        "API 요청 속도 제한 근접: rate={}req/s",
        "오래된 데이터 감지: last_update={}",
        "비정상 종료된 작업 감지: job_id={}",
        "타임아웃 발생: operation={}, timeout={}s"
    ],
    'ERROR': [
        "데이터베이스 연결 실패: host={}, error={}",
        "API 요청 실패: endpoint={}, status_code={}, error={}",
        "인증 실패: user_id={}, reason={}",
        "파일 읽기 오류: file={}, error={}",
        "JSON 파싱 실패: data={}, error={}",
        "네트워크 오류: host={}, error={}",
        "메모리 부족: required={}MB, available={}MB",
        "트랜잭션 롤백: tx_id={}, reason={}",
        "외부 서비스 응답 없음: service={}, timeout={}s",
        "데이터 검증 실패: field={}, value={}, error={}"
    ],
    'FATAL': [
        "OutOfMemoryError: Java heap space",
        "데이터베이스 연결 풀 고갈",
        "치명적 설정 오류: config={}, error={}",
        "서비스 시작 실패: error={}",
        "디스크 공간 부족: path={}, available={}MB",
        "크리티컬 스레드 종료: thread_name={}",
        "시스템 리소스 고갈",
        "복구 불가능한 데이터 손상: table={}",
        "보안 인증서 만료: cert={}",
        "클러스터 통신 실패: nodes={}"
    ]
}

# HTTP 상태 코드
HTTP_STATUS = {
    'INFO': [200, 201, 204, 301, 302, 304],
    'WARN': [400, 401, 403, 404, 409, 429],
    'ERROR': [500, 502, 503, 504],
    'FATAL': [500, 503]
}

# 로거 설정 함수
def setup_logger(service_name, log_format='text'):
    """로거 설정"""
    logger = logging.getLogger(service_name)
    logger.setLevel(getattr(logging, LOG_LEVEL))
    
    # 기존 핸들러 제거
    logger.handlers = []
    
    # 파일 핸들러 (로테이션)
    log_file = os.path.join(LOG_DIR, f'{service_name}.log')
    file_handler = RotatingFileHandler(
        log_file,
        maxBytes=10*1024*1024,  # 10MB
        backupCount=5
    )
    
    if log_format == 'json':
        # JSON 포맷
        file_handler.setFormatter(JsonFormatter())
    else:
        # 텍스트 포맷
        formatter = logging.Formatter(
            '%(asctime)s %(levelname)s [%(name)s] %(message)s',
            datefmt='%Y-%m-%d %H:%M:%S'
        )
        file_handler.setFormatter(formatter)
    
    logger.addHandler(file_handler)
    
    # 콘솔 핸들러
    console_handler = logging.StreamHandler(sys.stdout)
    console_handler.setFormatter(file_handler.formatter)
    logger.addHandler(console_handler)
    
    return logger

class JsonFormatter(logging.Formatter):
    """JSON 형식 로그 포맷터"""
    
    def format(self, record):
        log_data = {
            'timestamp': datetime.utcnow().isoformat() + 'Z',
            'level': record.levelname,
            'service': record.name,
            'message': record.getMessage(),
            'host': os.getenv('HOSTNAME', 'localhost'),
            'environment': 'production'
        }
        
        # 추가 필드
        if hasattr(record, 'user_id'):
            log_data['user_id'] = record.user_id
        if hasattr(record, 'request_id'):
            log_data['request_id'] = record.request_id
        if hasattr(record, 'response_time'):
            log_data['response_time'] = record.response_time
        if hasattr(record, 'status_code'):
            log_data['status_code'] = record.status_code
        
        return json.dumps(log_data, ensure_ascii=False)

def generate_random_log(logger, service_name):
    """랜덤 로그 생성"""
    
    # 로그 레벨 확률 (INFO: 70%, WARN: 20%, ERROR: 9%, FATAL: 1%)
    level_weights = [0.70, 0.20, 0.09, 0.01]
    level = random.choices(['INFO', 'WARN', 'ERROR', 'FATAL'], weights=level_weights)[0]
    
    # 로그 메시지 선택
    message_template = random.choice(LOG_MESSAGES[level])
    
    # 메시지 파라미터 생성
    params = []
    param_count = message_template.count('{}')
    
    for _ in range(param_count):
        if 'user_id' in message_template:
            params.append(f'user_{random.randint(1000, 9999)}')
        elif 'endpoint' in message_template:
            endpoints = ['/api/users', '/api/orders', '/api/payments', '/api/auth/login', '/api/products']
            params.append(random.choice(endpoints))
        elif 'response_time' in message_template or 'timeout' in message_template:
            params.append(random.randint(100, 5000))
        elif 'status_code' in message_template:
            params.append(random.choice(HTTP_STATUS[level]))
        elif 'retry_count' in message_template:
            params.append(random.randint(1, 5))
        elif 'rate' in message_template:
            params.append(random.randint(50, 150))
        elif '%' in message_template or 'MB' in message_template:
            params.append(random.randint(50, 95))
        elif 'host' in message_template:
            params.append(f'db-{random.randint(1, 5)}.example.com')
        elif 'error' in message_template:
            errors = [
                'Connection refused',
                'Timeout exceeded',
                'Invalid credentials',
                'Resource not found',
                'Permission denied',
                'Invalid format'
            ]
            params.append(random.choice(errors))
        elif 'key' in message_template:
            params.append(f'cache:key:{random.randint(1, 1000)}')
        elif 'job_id' in message_template or 'tx_id' in message_template or 'session_id' in message_template:
            params.append(f'{random.randint(100000, 999999)}')
        elif 'field' in message_template:
            params.append(random.choice(['email', 'username', 'phone', 'address']))
        elif 'value' in message_template:
            params.append(random.choice(['invalid_email', 'null', 'empty', '123']))
        else:
            params.append(random.randint(1, 100))
    
    message = message_template.format(*params)
    
    # 로그 레벨에 따라 기록
    log_method = getattr(logger, level.lower())
    log_method(message)
    
    return level, message

def simulate_traffic_pattern():
    """시간대별 트래픽 패턴 시뮬레이션"""
    hour = datetime.now().hour
    
    # 낮 시간(9-18시)에는 로그가 많고, 밤 시간에는 적음
    if 9 <= hour < 18:
        return random.uniform(0.5, 2.0)  # 더 자주 로그 생성
    elif 0 <= hour < 6:
        return random.uniform(3.0, 10.0)  # 덜 자주 로그 생성
    else:
        return random.uniform(1.0, 5.0)  # 중간 정도

def main():
    """메인 함수"""
    print("=" * 60)
    print("로그 생성기 시작")
    print("=" * 60)
    print(f"로그 디렉토리: {LOG_DIR}")
    print(f"로그 레벨: {LOG_LEVEL}")
    print(f"로그 생성 간격: {LOG_INTERVAL}초")
    print(f"로그 포맷: {LOG_FORMAT}")
    print(f"서비스 수: {len(SERVICES)}")
    print("=" * 60)
    
    # 각 서비스별 로거 생성
    loggers = {}
    for service in SERVICES:
        loggers[service] = setup_logger(service, LOG_FORMAT)
        print(f"✓ {service} 로거 초기화 완료")
    
    print("\n로그 생성 시작...\n")
    
    # 로그 생성 루프
    try:
        log_count = 0
        while True:
            # 랜덤하게 서비스 선택
            service = random.choice(SERVICES)
            logger = loggers[service]
            
            # 로그 생성
            level, message = generate_random_log(logger, service)
            log_count += 1
            
            # 통계 출력 (100개마다)
            if log_count % 100 == 0:
                print(f"[통계] 생성된 로그: {log_count}개")
            
            # 트래픽 패턴에 따른 대기
            wait_time = simulate_traffic_pattern() * LOG_INTERVAL
            time.sleep(wait_time)
            
    except KeyboardInterrupt:
        print("\n\n로그 생성기 종료")
        print(f"총 생성된 로그: {log_count}개")
        sys.exit(0)
    except Exception as e:
        print(f"\n오류 발생: {e}")
        sys.exit(1)

if __name__ == '__main__':
    main()

