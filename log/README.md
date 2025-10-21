# 로그 수집 및 분석 시스템 (Log Collection & Analysis System)

## 📋 프로젝트 개요

서버 및 애플리케이션에서 발생한 로그를 실시간으로 수집, 처리, 분석하여 대시보드에 시각화하는 종합 로그 관리 시스템입니다.

## 🏗️ 시스템 아키텍처

```
[애플리케이션] → [Logstash] → [Kafka] → [Logstash Consumer] → [Elasticsearch]
                                                                        ↓
                                                                    [Kibana]
[서버 메트릭] → [Prometheus] → [Grafana]
                                  ↓
                            [알림 시스템] → [Slack/Email]
```

## 🛠️ 기술 스택

- **로그 수집 및 처리**: Logstash, Kafka
- **로그 저장 및 검색**: Elasticsearch
- **시각화**: Kibana, Grafana
- **모니터링**: Prometheus, AlertManager
- **컨테이너화**: Docker, Docker Compose
- **로그 생성**: Python (샘플 애플리케이션)

## 📁 프로젝트 구조

```
log-analysis-system/
├── docker-compose.yml              # 전체 시스템 오케스트레이션
├── .env                            # 환경 변수 설정
├── README.md                       # 프로젝트 문서
├── ARCHITECTURE.md                 # 아키텍처 상세 문서
├── CHECKLIST.md                    # 개발 체크리스트
│
├── logstash/                       # Logstash 설정
│   ├── pipeline/
│   │   ├── logstash-input.conf    # 로그 수집 설정
│   │   └── logstash-output.conf   # Kafka 출력 설정
│   └── config/
│       └── logstash.yml            # Logstash 기본 설정
│
├── kafka/                          # Kafka 설정
│   └── config/
│       └── server.properties       # Kafka 서버 설정
│
├── elasticsearch/                  # Elasticsearch 설정
│   ├── config/
│   │   └── elasticsearch.yml      # ES 기본 설정
│   └── templates/
│       └── log-template.json      # 로그 인덱스 템플릿
│
├── kibana/                         # Kibana 설정
│   ├── config/
│   │   └── kibana.yml             # Kibana 기본 설정
│   └── dashboards/
│       └── log-dashboard.ndjson   # 대시보드 설정
│
├── prometheus/                     # Prometheus 설정
│   ├── prometheus.yml             # Prometheus 설정
│   ├── alerts.yml                 # 알림 규칙
│   └── alert.rules.yml            # 상세 알림 규칙
│
├── grafana/                        # Grafana 설정
│   ├── provisioning/
│   │   ├── datasources/
│   │   │   └── datasource.yml     # 데이터소스 설정
│   │   └── dashboards/
│   │       ├── dashboard.yml      # 대시보드 프로비저닝
│   │       └── log-metrics.json   # 로그 메트릭 대시보드
│   └── config/
│       └── grafana.ini            # Grafana 설정
│
├── alertmanager/                   # AlertManager 설정
│   └── config.yml                 # 알림 설정 (Slack, Email)
│
├── app/                            # 샘플 로그 생성 애플리케이션
│   ├── log_generator.py           # 로그 생성기
│   ├── requirements.txt           # Python 의존성
│   └── Dockerfile                 # 앱 컨테이너화
│
└── scripts/                        # 유틸리티 스크립트
    ├── start.sh                   # 시스템 시작
    ├── stop.sh                    # 시스템 종료
    ├── setup.sh                   # 초기 설정
    └── health-check.sh            # 헬스 체크
```

## 🚀 빠른 시작

### 1. 사전 요구사항

- Docker 20.10 이상
- Docker Compose 2.0 이상
- 최소 8GB RAM
- 최소 20GB 디스크 공간

### 2. 설치 및 실행

```bash
# 1. 프로젝트 클론 및 이동
cd log-analysis-system

# 2. 환경 설정
cp .env.example .env

# 3. 초기 설정 실행
chmod +x scripts/*.sh
./scripts/setup.sh

# 4. 전체 시스템 시작
docker-compose up -d

# 5. 헬스 체크
./scripts/health-check.sh
```

### 3. 서비스 접속

| 서비스 | URL | 설명 |
|--------|-----|------|
| Kibana | http://localhost:5601 | 로그 검색 및 시각화 |
| Grafana | http://localhost:3000 | 메트릭 대시보드 (admin/admin) |
| Prometheus | http://localhost:9090 | 메트릭 수집 및 쿼리 |
| Elasticsearch | http://localhost:9200 | 로그 저장소 API |
| AlertManager | http://localhost:9093 | 알림 관리 |

## 📊 주요 기능

### 1. 로그 수집 및 필터링
- 다양한 소스에서 로그 수집 (파일, syslog, API)
- 실시간 로그 필터링 및 파싱
- Kafka를 통한 분산 처리

### 2. 로그 저장 및 분석
- Elasticsearch에 효율적인 인덱싱
- 날짜 기반 인덱스 자동 생성
- 전문 검색 및 집계 분석

### 3. 실시간 대시보드
- Kibana: 로그 트렌드, 에러율, 검색
- Grafana: 시스템 메트릭, 성능 모니터링

### 4. 알림 시스템
- ERROR 로그 실시간 감지
- Slack, Email 알림 발송
- 임계값 기반 알림 설정

## ⚙️ 설정 가이드

### Logstash 파이프라인 설정

```ruby
# logstash/pipeline/logstash-input.conf
input {
  file {
    path => "/var/log/app/*.log"
    start_position => "beginning"
    sincedb_path => "/dev/null"
  }
}

filter {
  grok {
    match => { "message" => "%{TIMESTAMP_ISO8601:timestamp} %{LOGLEVEL:level} %{GREEDYDATA:message}" }
  }
}

output {
  kafka {
    bootstrap_servers => "kafka:9092"
    topic_id => "logs"
  }
}
```

### Elasticsearch 인덱스 템플릿

```json
{
  "index_patterns": ["logs-*"],
  "settings": {
    "number_of_shards": 3,
    "number_of_replicas": 1
  },
  "mappings": {
    "properties": {
      "timestamp": { "type": "date" },
      "level": { "type": "keyword" },
      "message": { "type": "text" }
    }
  }
}
```

## 🎯 도전 과제 및 해결 방안

### 1. 실시간 로그 처리
- **도전**: 초당 수천 건의 로그 실시간 처리
- **해결**: Kafka 파티셔닝, Logstash 워커 증가, 배치 처리

### 2. 대규모 데이터 저장 및 분석
- **도전**: TB급 로그 데이터의 효율적인 저장
- **해결**: 
  - 날짜 기반 인덱스 분리
  - ILM(Index Lifecycle Management) 정책
  - 데이터 압축 및 아카이빙

### 3. 대시보드 성능 최적화
- **도전**: 대용량 데이터 조회 시 느린 응답
- **해결**: 
  - 집계 쿼리 최적화
  - 캐싱 전략
  - 시간 범위 제한

### 4. 시스템 확장성
- **도전**: 트래픽 증가에 따른 확장
- **해결**: 
  - 수평적 확장 (Kafka, Elasticsearch 클러스터)
  - 로드 밸런싱
  - 자동 스케일링

## 📈 모니터링 및 알림

### Prometheus 메트릭
- 로그 처리량 (logs/second)
- Elasticsearch 인덱싱 속도
- Kafka 컨슈머 랙
- 시스템 리소스 사용률

### 알림 규칙
- ERROR 로그 발생 (1분 내 10건 이상)
- 시스템 디스크 사용률 85% 이상
- Elasticsearch 클러스터 상태 RED
- Kafka 컨슈머 랙 증가

## 🔧 문제 해결

### Elasticsearch 메모리 부족
```bash
# docker-compose.yml에서 메모리 증가
environment:
  - "ES_JAVA_OPTS=-Xms2g -Xmx2g"
```

### Kafka 연결 실패
```bash
# Kafka 상태 확인
docker-compose exec kafka kafka-topics.sh --list --bootstrap-server localhost:9092
```

### Logstash 파이프라인 디버깅
```bash
# 로그 확인
docker-compose logs -f logstash
```

## 📚 참고 자료

- [Elasticsearch 공식 문서](https://www.elastic.co/guide/en/elasticsearch/reference/current/index.html)
- [Logstash 설정 가이드](https://www.elastic.co/guide/en/logstash/current/index.html)
- [Kafka 문서](https://kafka.apache.org/documentation/)
- [Prometheus 쿼리 언어](https://prometheus.io/docs/prometheus/latest/querying/basics/)
- [Grafana 대시보드 가이드](https://grafana.com/docs/grafana/latest/)

## 🤝 기여

이슈와 PR을 환영합니다!

## 📄 라이선스

MIT License

## 👥 연락처

프로젝트 관련 문의: [이메일 주소]

---

**Last Updated**: 2025-10-21

