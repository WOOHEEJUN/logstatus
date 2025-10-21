# 트러블슈팅 가이드

이 문서는 로그 수집 및 분석 시스템 운영 중 발생할 수 있는 일반적인 문제와 해결 방법을 다룹니다.

## 목차

1. [일반적인 문제](#일반적인-문제)
2. [Elasticsearch 문제](#elasticsearch-문제)
3. [Logstash 문제](#logstash-문제)
4. [Kafka 문제](#kafka-문제)
5. [Kibana 문제](#kibana-문제)
6. [Grafana 문제](#grafana-문제)
7. [성능 문제](#성능-문제)
8. [네트워크 문제](#네트워크-문제)

---

## 일반적인 문제

### 컨테이너가 시작되지 않음

**증상**: `docker-compose up -d` 실행 시 일부 컨테이너가 시작되지 않음

**해결 방법**:

```bash
# 1. 컨테이너 로그 확인
docker-compose logs [service-name]

# 2. 포트 충돌 확인
netstat -ano | findstr "9200"  # Windows
lsof -i :9200                   # Linux/Mac

# 3. 리소스 확인
docker stats

# 4. 컨테이너 재생성
docker-compose down
docker-compose up -d
```

### 메모리 부족 오류

**증상**: `OutOfMemoryError` 또는 컨테이너가 자주 재시작됨

**해결 방법**:

```yaml
# docker-compose.yml에서 메모리 제한 증가
services:
  elasticsearch:
    environment:
      - "ES_JAVA_OPTS=-Xms4g -Xmx4g"  # 2g → 4g로 증가
    mem_limit: 8g  # 4g → 8g로 증가
```

### 디스크 공간 부족

**증상**: "No space left on device" 오류

**해결 방법**:

```bash
# 1. 디스크 사용량 확인
df -h

# 2. Docker 정리
docker system prune -a --volumes

# 3. 오래된 로그 삭제
docker-compose exec elasticsearch curl -X DELETE "localhost:9200/logs-2024.01.*"

# 4. 로그 보관 정책 조정 (.env 파일)
LOG_RETENTION_DAYS=7  # 30 → 7로 줄임
```

---

## Elasticsearch 문제

### 클러스터 상태가 RED

**증상**: Elasticsearch 클러스터 상태가 RED

**원인**: 샤드 할당 실패, 노드 장애, 디스크 공간 부족

**해결 방법**:

```bash
# 1. 클러스터 상태 확인
curl -X GET "localhost:9200/_cluster/health?pretty"

# 2. 샤드 상태 확인
curl -X GET "localhost:9200/_cat/shards?v"

# 3. 할당되지 않은 샤드 확인
curl -X GET "localhost:9200/_cat/shards?h=index,shard,prirep,state,unassigned.reason"

# 4. 샤드 재할당
curl -X POST "localhost:9200/_cluster/reroute?retry_failed=true"

# 5. 읽기 전용 모드 해제 (디스크 공간 부족 시)
curl -X PUT "localhost:9200/_all/_settings" -H 'Content-Type: application/json' -d'
{
  "index.blocks.read_only_allow_delete": null
}'
```

### Elasticsearch 연결 거부

**증상**: "Connection refused" 또는 "Unable to connect to Elasticsearch"

**해결 방법**:

```bash
# 1. Elasticsearch 실행 확인
docker-compose ps elasticsearch

# 2. 로그 확인
docker-compose logs elasticsearch

# 3. 포트 확인
curl -X GET "localhost:9200"

# 4. 네트워크 확인
docker network inspect log-analysis-system_elk-network
```

### JVM 힙 메모리 부족

**증상**: "java.lang.OutOfMemoryError: Java heap space"

**해결 방법**:

```yaml
# docker-compose.yml 수정
elasticsearch:
  environment:
    - "ES_JAVA_OPTS=-Xms4g -Xmx4g"  # 힙 크기 증가
```

```bash
# 또는 .env 파일 수정
ES_JAVA_OPTS=-Xms4g -Xmx4g
```

---

## Logstash 문제

### 파이프라인 시작 실패

**증상**: Logstash가 시작되지 않거나 파이프라인 오류 발생

**해결 방법**:

```bash
# 1. 파이프라인 설정 검증
docker-compose exec logstash bin/logstash --config.test_and_exit -f /usr/share/logstash/pipeline/logstash.conf

# 2. 로그 확인
docker-compose logs logstash | grep ERROR

# 3. 파이프라인 통계 확인
curl -X GET "localhost:9600/_node/stats/pipelines?pretty"
```

### Grok 파싱 실패

**증상**: "_grokparsefailure" 태그가 있는 이벤트

**해결 방법**:

```ruby
# logstash.conf에서 멀티 패턴 사용
filter {
  grok {
    match => {
      "message" => [
        "%{TIMESTAMP_ISO8601:timestamp} %{LOGLEVEL:level} %{GREEDYDATA:log_message}",
        "%{GREEDYDATA:log_message}"  # 폴백 패턴
      ]
    }
  }
}
```

```bash
# Grok 패턴 테스트 (Kibana Dev Tools)
POST _ingest/pipeline/_simulate
{
  "pipeline": {
    "processors": [
      {
        "grok": {
          "field": "message",
          "patterns": ["%{TIMESTAMP_ISO8601:timestamp} %{LOGLEVEL:level}"]
        }
      }
    ]
  },
  "docs": [
    {
      "_source": {
        "message": "2024-01-21 10:30:45 INFO Test message"
      }
    }
  ]
}
```

### Kafka 연결 실패

**증상**: "Error connecting to Kafka broker"

**해결 방법**:

```bash
# 1. Kafka 상태 확인
docker-compose ps kafka

# 2. Kafka 토픽 확인
docker-compose exec kafka kafka-topics.sh --list --bootstrap-server localhost:9092

# 3. 연결 테스트
docker-compose exec kafka kafka-console-consumer.sh --bootstrap-server localhost:9092 --topic logs --from-beginning --max-messages 10
```

---

## Kafka 문제

### 컨슈머 랙 증가

**증상**: Kafka 컨슈머 랙이 계속 증가

**해결 방법**:

```bash
# 1. 컨슈머 그룹 확인
docker-compose exec kafka kafka-consumer-groups.sh --bootstrap-server localhost:9092 --group logstash-consumer-group --describe

# 2. 컨슈머 증가 (logstash.conf 수정)
kafka {
  consumer_threads => 5  # 3 → 5로 증가
}

# 3. 파티션 증가
docker-compose exec kafka kafka-topics.sh --bootstrap-server localhost:9092 --alter --topic logs --partitions 5
```

### 브로커 연결 실패

**증상**: "Connection to node -1 could not be established"

**해결 방법**:

```bash
# 1. Zookeeper 상태 확인
docker-compose ps zookeeper

# 2. Kafka 로그 확인
docker-compose logs kafka | grep ERROR

# 3. 재시작
docker-compose restart zookeeper
sleep 10
docker-compose restart kafka
```

---

## Kibana 문제

### Kibana가 로드되지 않음

**증상**: "Kibana server is not ready yet"

**해결 방법**:

```bash
# 1. Elasticsearch 연결 확인
docker-compose logs kibana | grep elasticsearch

# 2. 상태 확인
curl -X GET "localhost:5601/api/status"

# 3. 캐시 정리
docker-compose exec kibana rm -rf /usr/share/kibana/optimize/*
docker-compose restart kibana
```

### 인덱스 패턴 생성 실패

**증상**: "No matching indices found" 또는 인덱스 패턴 생성 안됨

**해결 방법**:

```bash
# 1. Elasticsearch 인덱스 확인
curl -X GET "localhost:9200/_cat/indices?v"

# 2. 인덱스 패턴 확인
curl -X GET "localhost:9200/.kibana/_search?pretty" | grep "index-pattern"

# 3. 수동으로 인덱스 패턴 생성
# Kibana UI → Management → Index Patterns → Create index pattern
# Pattern: logs-*
# Time field: @timestamp
```

---

## Grafana 문제

### 데이터소스 연결 실패

**증상**: "Bad Gateway" 또는 데이터소스 연결 오류

**해결 방법**:

```bash
# 1. Prometheus 상태 확인
curl -X GET "localhost:9090/-/healthy"

# 2. Grafana 로그 확인
docker-compose logs grafana | grep datasource

# 3. 데이터소스 재등록
# Grafana UI → Configuration → Data Sources → Add data source
# URL: http://prometheus:9090 (컨테이너 이름 사용)
```

### 대시보드가 표시되지 않음

**증상**: 대시보드가 비어있거나 데이터가 없음

**해결 방법**:

```bash
# 1. 쿼리 테스트 (Prometheus)
curl "http://localhost:9090/api/v1/query?query=up"

# 2. 시간 범위 확인 (대시보드 우측 상단)
# Last 1 hour → Last 24 hours로 변경

# 3. 패널 쿼리 확인
# Edit Panel → Query Inspector → Refresh
```

---

## 성능 문제

### 느린 검색 속도

**증상**: Kibana 또는 Elasticsearch 검색이 느림

**해결 방법**:

```bash
# 1. 느린 쿼리 로그 활성화
curl -X PUT "localhost:9200/_cluster/settings" -H 'Content-Type: application/json' -d'
{
  "transient": {
    "logger.index.search.slowlog": "DEBUG",
    "logger.index.indexing.slowlog": "DEBUG"
  }
}'

# 2. 검색 프로파일링
POST /logs-*/_search
{
  "profile": true,
  "query": {
    "match_all": {}
  }
}

# 3. 인덱스 최적화
curl -X POST "localhost:9200/logs-*/_forcemerge?max_num_segments=1"
```

### 높은 CPU 사용률

**증상**: 컨테이너 CPU 사용률이 계속 높음

**해결 방법**:

```bash
# 1. 리소스 사용 확인
docker stats

# 2. 쿼리 최적화
# - 와일드카드 쿼리 제한
# - 시간 범위 제한
# - 집계 쿼리 최적화

# 3. 샤드 수 최적화
# 인덱스 템플릿에서 샤드 수 조정 (3 → 1)
```

### 메모리 누수

**증상**: 메모리 사용량이 계속 증가

**해결 방법**:

```bash
# 1. 힙 덤프 생성
docker-compose exec elasticsearch jmap -dump:live,format=b,file=/tmp/heap.bin 1

# 2. GC 로그 확인
docker-compose logs elasticsearch | grep "GC"

# 3. 캐시 정리
curl -X POST "localhost:9200/_cache/clear"
```

---

## 네트워크 문제

### 컨테이너 간 통신 실패

**증상**: "Connection refused" 또는 타임아웃

**해결 방법**:

```bash
# 1. 네트워크 확인
docker network ls
docker network inspect log-analysis-system_elk-network

# 2. DNS 해석 확인
docker-compose exec logstash ping elasticsearch

# 3. 방화벽 규칙 확인
# Windows: netsh advfirewall show allprofiles
# Linux: iptables -L
```

### 포트 충돌

**증상**: "Address already in use" 오류

**해결 방법**:

```bash
# 1. 포트 사용 확인 (Windows)
netstat -ano | findstr "9200"

# 2. 포트 사용 확인 (Linux/Mac)
lsof -i :9200

# 3. 프로세스 종료 (Windows)
taskkill /PID [PID] /F

# 4. 프로세스 종료 (Linux/Mac)
kill -9 [PID]

# 5. 대체 포트 사용 (docker-compose.yml)
ports:
  - "9201:9200"  # 9200 대신 9201 사용
```

---

## 도움이 필요하신가요?

### 로그 수집

모든 로그를 수집하여 분석하려면:

```bash
# 모든 서비스 로그
docker-compose logs > all-logs.txt

# 특정 서비스 로그
docker-compose logs elasticsearch > elasticsearch.log
docker-compose logs logstash > logstash.log
```

### 시스템 정보

```bash
# 시스템 정보 수집
./scripts/health-check.sh > system-info.txt
docker-compose ps >> system-info.txt
docker stats --no-stream >> system-info.txt
```

### 추가 리소스

- [Elasticsearch 공식 문서](https://www.elastic.co/guide/en/elasticsearch/reference/current/index.html)
- [Logstash 트러블슈팅](https://www.elastic.co/guide/en/logstash/current/troubleshooting.html)
- [Kafka 트러블슈팅](https://kafka.apache.org/documentation/#troubleshooting)
- [Prometheus 트러블슈팅](https://prometheus.io/docs/prometheus/latest/troubleshooting/)

---

**문서 버전**: 1.0  
**최종 업데이트**: 2025-10-21

