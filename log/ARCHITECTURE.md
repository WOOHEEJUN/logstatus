# 시스템 아키텍처 상세 문서

## 1. 전체 시스템 구조

### 1.1 데이터 플로우

```
┌─────────────────┐
│  애플리케이션    │
│  로그 생성       │
└────────┬────────┘
         │ 로그 파일
         ↓
┌─────────────────┐
│   Logstash      │
│  (Input/Filter) │
└────────┬────────┘
         │ 파싱된 로그
         ↓
┌─────────────────┐
│     Kafka       │
│  (메시지 큐)     │
└────────┬────────┘
         │ 스트리밍 로그
         ↓
┌─────────────────┐
│   Logstash      │
│  (Consumer)     │
└────────┬────────┘
         │ 정제된 로그
         ↓
┌─────────────────┐     ┌──────────────┐
│ Elasticsearch   │────→│   Kibana     │
│  (로그 저장소)   │     │ (시각화)     │
└─────────────────┘     └──────────────┘

┌─────────────────┐     ┌──────────────┐
│  Prometheus     │────→│   Grafana    │
│  (메트릭 수집)   │     │ (메트릭 시각화)│
└────────┬────────┘     └──────────────┘
         │
         ↓
┌─────────────────┐     ┌──────────────┐
│  AlertManager   │────→│ Slack/Email  │
│  (알림 관리)     │     │   (알림)     │
└─────────────────┘     └──────────────┘
```

## 2. 컴포넌트별 상세 설명

### 2.1 Logstash (로그 수집 및 필터링)

**역할**: 
- 다양한 소스에서 로그 수집
- 로그 파싱 및 필터링
- Kafka로 로그 전송

**주요 플러그인**:
- `input`: file, syslog, beats, tcp
- `filter`: grok, mutate, date, json
- `output`: kafka, elasticsearch

**성능 최적화**:
```yaml
pipeline.workers: 4           # 병렬 처리 워커 수
pipeline.batch.size: 125      # 배치 크기
pipeline.batch.delay: 50      # 배치 지연 시간 (ms)
```

### 2.2 Kafka (메시지 스트리밍)

**역할**:
- 로그 데이터 버퍼링
- 실시간 스트리밍 처리
- 분산 메시징 시스템

**토픽 구성**:
- `logs`: 일반 애플리케이션 로그
- `errors`: 에러 레벨 로그
- `metrics`: 메트릭 데이터

**파티션 전략**:
```
토픽: logs
파티션: 3개
복제 계수: 2
보관 기간: 7일
```

**성능 설정**:
```properties
num.partitions=3
default.replication.factor=2
log.retention.hours=168
compression.type=lz4
```

### 2.3 Elasticsearch (로그 저장 및 검색)

**역할**:
- 로그 데이터 인덱싱 및 저장
- 전문 검색 엔진
- 집계 분석

**인덱스 전략**:
```
로그 인덱스: logs-YYYY.MM.DD
에러 인덱스: errors-YYYY.MM.DD
메트릭 인덱스: metrics-YYYY.MM.DD
```

**인덱스 템플릿**:
```json
{
  "index_patterns": ["logs-*"],
  "settings": {
    "number_of_shards": 3,
    "number_of_replicas": 1,
    "refresh_interval": "5s",
    "codec": "best_compression"
  },
  "mappings": {
    "properties": {
      "@timestamp": { "type": "date" },
      "level": { "type": "keyword" },
      "service": { "type": "keyword" },
      "message": { 
        "type": "text",
        "fields": {
          "keyword": { "type": "keyword" }
        }
      },
      "host": { "type": "keyword" },
      "tags": { "type": "keyword" }
    }
  }
}
```

**ILM(Index Lifecycle Management) 정책**:
```
Hot (0-2일): 실시간 검색 및 쓰기
Warm (3-7일): 읽기 전용, 압축
Cold (8-30일): 스냅샷 저장
Delete (31일+): 삭제
```

### 2.4 Kibana (로그 시각화)

**역할**:
- 로그 검색 인터페이스
- 대시보드 생성 및 관리
- 시각화 도구

**주요 대시보드**:
1. **로그 개요 대시보드**
   - 시간별 로그 볼륨
   - 로그 레벨 분포
   - Top 서비스

2. **에러 분석 대시보드**
   - 에러 발생 추이
   - 에러 유형별 분류
   - 영향받는 서비스

3. **성능 모니터링 대시보드**
   - 응답 시간
   - 처리량
   - 리소스 사용률

### 2.5 Prometheus (메트릭 수집)

**역할**:
- 시스템 메트릭 수집
- 시계열 데이터 저장
- 알림 규칙 평가

**수집 메트릭**:
```yaml
# 시스템 메트릭
- node_cpu_seconds_total
- node_memory_MemAvailable_bytes
- node_disk_io_time_seconds_total

# 애플리케이션 메트릭
- logs_processed_total
- logs_error_rate
- logstash_events_in

# Elasticsearch 메트릭
- elasticsearch_cluster_health_status
- elasticsearch_indices_docs
- elasticsearch_jvm_memory_used_bytes
```

**스크랩 설정**:
```yaml
scrape_configs:
  - job_name: 'elasticsearch'
    static_configs:
      - targets: ['elasticsearch:9200']
    scrape_interval: 15s
    
  - job_name: 'logstash'
    static_configs:
      - targets: ['logstash:9600']
    scrape_interval: 15s
```

### 2.6 Grafana (메트릭 시각화)

**역할**:
- Prometheus 데이터 시각화
- 종합 모니터링 대시보드
- 알림 통합

**주요 대시보드**:
1. **시스템 모니터링**
   - CPU, 메모리, 디스크 사용률
   - 네트워크 트래픽
   - 컨테이너 상태

2. **로그 처리 파이프라인**
   - Logstash 처리량
   - Kafka 컨슈머 랙
   - Elasticsearch 인덱싱 속도

3. **애플리케이션 메트릭**
   - 로그 생성 속도
   - 에러율
   - 응답 시간

### 2.7 AlertManager (알림 관리)

**역할**:
- 알림 라우팅
- 알림 그룹핑 및 중복 제거
- 알림 채널 관리 (Slack, Email)

**알림 규칙**:
```yaml
groups:
  - name: logs
    rules:
      # 에러 로그 급증
      - alert: HighErrorRate
        expr: rate(logs_error_total[5m]) > 10
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "높은 에러 발생률 감지"
          description: "{{ $value }} 에러/초"
      
      # Elasticsearch 클러스터 상태
      - alert: ElasticsearchClusterRed
        expr: elasticsearch_cluster_health_status{color="red"} == 1
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "Elasticsearch 클러스터 상태 RED"
      
      # 디스크 공간 부족
      - alert: DiskSpaceWarning
        expr: (node_filesystem_avail_bytes / node_filesystem_size_bytes) < 0.15
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "디스크 공간 부족 (15% 미만)"
```

## 3. 확장성 및 고가용성

### 3.1 수평적 확장

**Elasticsearch 클러스터**:
```yaml
# 3개 노드 클러스터 구성
elasticsearch-node-1:
  - Master, Data, Ingest
elasticsearch-node-2:
  - Master, Data
elasticsearch-node-3:
  - Master, Data
```

**Kafka 클러스터**:
```yaml
# 3개 브로커 클러스터
kafka-broker-1:
  broker.id: 1
kafka-broker-2:
  broker.id: 2
kafka-broker-3:
  broker.id: 3
```

### 3.2 데이터 백업 및 복구

**Elasticsearch 스냅샷**:
```bash
# 스냅샷 저장소 생성
PUT _snapshot/backup_repo
{
  "type": "fs",
  "settings": {
    "location": "/mnt/backups"
  }
}

# 일일 스냅샷 정책
PUT _slm/policy/daily-snapshots
{
  "schedule": "0 0 1 * * ?",
  "retention": {
    "expire_after": "30d"
  }
}
```

### 3.3 로드 밸런싱

```
         ┌──────────────┐
         │   HAProxy    │
         └──────┬───────┘
                │
      ┌─────────┼─────────┐
      ↓         ↓         ↓
┌──────────┬──────────┬──────────┐
│ Logstash │ Logstash │ Logstash │
│  Node 1  │  Node 2  │  Node 3  │
└──────────┴──────────┴──────────┘
```

## 4. 보안 고려사항

### 4.1 인증 및 권한

- Elasticsearch: X-Pack Security
- Kibana: SAML/LDAP 통합
- Grafana: OAuth2 인증

### 4.2 데이터 암호화

- 전송 중: TLS/SSL
- 저장 시: Elasticsearch 암호화

### 4.3 네트워크 보안

```yaml
# Docker 네트워크 격리
networks:
  frontend:
    # Kibana, Grafana
  backend:
    # Elasticsearch, Kafka
    internal: true
```

## 5. 성능 최적화 전략

### 5.1 Elasticsearch 최적화

```yaml
# JVM 힙 크기 (물리 메모리의 50%)
ES_JAVA_OPTS: "-Xms4g -Xmx4g"

# 벌크 큐 크기 증가
thread_pool.bulk.queue_size: 1000

# 리프레시 간격 증가
index.refresh_interval: 30s
```

### 5.2 Logstash 최적화

```yaml
# 워커 수 = CPU 코어 수
pipeline.workers: 8

# 배치 크기 증가
pipeline.batch.size: 1000
pipeline.batch.delay: 5
```

### 5.3 Kafka 최적화

```properties
# 배치 설정
batch.size=65536
linger.ms=10

# 압축
compression.type=lz4

# 버퍼 메모리
buffer.memory=33554432
```

## 6. 모니터링 메트릭

### 6.1 핵심 성능 지표 (KPI)

| 메트릭 | 목표 | 임계값 |
|--------|------|--------|
| 로그 처리 지연 | < 5초 | 10초 |
| Elasticsearch 인덱싱 속도 | > 10,000/초 | 5,000/초 |
| Kafka 컨슈머 랙 | < 1,000 | 5,000 |
| 디스크 사용률 | < 80% | 85% |
| CPU 사용률 | < 70% | 90% |
| 메모리 사용률 | < 80% | 90% |

### 6.2 가용성 메트릭

- Uptime: 99.9%
- 데이터 손실률: 0%
- 평균 복구 시간 (MTTR): < 15분

## 7. 장애 대응 시나리오

### 7.1 Elasticsearch 노드 장애

1. 클러스터 자동 재조정
2. 레플리카에서 샤드 복구
3. 알림 발송
4. 수동 노드 재시작

### 7.2 Kafka 브로커 장애

1. 파티션 리더 재선출
2. 컨슈머 리밸런싱
3. 데이터 복제 확인

### 7.3 Logstash 파이프라인 오류

1. Dead Letter Queue (DLQ) 활성화
2. 오류 로그 수집
3. 파이프라인 재시작

---

**문서 버전**: 1.0
**최종 업데이트**: 2025-10-21

