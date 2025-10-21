# 빠른 시작 가이드

이 가이드는 로그 수집 및 분석 시스템을 5분 안에 시작하고 실행하는 방법을 안내합니다.

## 📋 사전 요구사항

시작하기 전에 다음이 설치되어 있는지 확인하세요:

- ✅ Docker (20.10 이상)
- ✅ Docker Compose (2.0 이상)
- ✅ 최소 8GB RAM
- ✅ 최소 20GB 여유 디스크 공간

### Docker 설치 확인

```bash
docker --version
docker-compose --version
```

## 🚀 5분 안에 시작하기

### 1단계: 프로젝트 다운로드

```bash
# Git을 사용하는 경우
git clone <repository-url>
cd log-analysis-system

# 또는 압축 파일을 다운로드한 경우
cd log-analysis-system
```

### 2단계: 초기 설정

```bash
# Windows PowerShell
.\scripts\setup.sh

# Linux/Mac
chmod +x scripts/*.sh
./scripts/setup.sh
```

이 스크립트는 다음을 수행합니다:
- ✅ 필요한 디렉토리 생성
- ✅ .env 파일 생성
- ✅ 권한 설정
- ✅ 설정 파일 검증

### 3단계: 시스템 시작

```bash
# Windows PowerShell
.\scripts\start.sh

# Linux/Mac
./scripts/start.sh
```

시스템이 시작되는 동안 다음을 볼 수 있습니다:
- 📦 Docker 이미지 빌드 (처음만)
- 🚀 컨테이너 시작
- ⏳ 서비스 헬스 체크 (약 30초)

### 4단계: 서비스 접속

모든 서비스가 준비되면 다음 URL로 접속할 수 있습니다:

| 서비스 | URL | 기본 계정 |
|--------|-----|----------|
| **Kibana** | http://localhost:5601 | - |
| **Grafana** | http://localhost:3000 | admin / admin |
| **Prometheus** | http://localhost:9090 | - |
| **Elasticsearch** | http://localhost:9200 | - |
| **AlertManager** | http://localhost:9093 | - |

## 🎉 첫 번째 대시보드 보기

### Kibana에서 로그 확인

1. **Kibana 열기**: http://localhost:5601

2. **인덱스 패턴 생성**:
   - 좌측 메뉴 → Management → Stack Management
   - Kibana → Index Patterns
   - "Create index pattern" 클릭
   - Index pattern name: `logs-*`
   - Time field: `@timestamp`
   - "Create index pattern" 클릭

3. **로그 보기**:
   - 좌측 메뉴 → Discover
   - 실시간으로 수집되는 로그 확인

### Grafana에서 메트릭 확인

1. **Grafana 열기**: http://localhost:3000
   - Username: `admin`
   - Password: `admin` (처음 로그인 시 변경 권장)

2. **대시보드 보기**:
   - 좌측 메뉴 → Dashboards
   - "로그 수집 및 분석 시스템 모니터링" 선택

3. **주요 메트릭 확인**:
   - 시스템 상태
   - 로그 처리량
   - CPU/메모리 사용률
   - Elasticsearch 성능

## 📊 로그가 생성되고 있나요?

시스템은 자동으로 샘플 로그를 생성합니다. 확인하려면:

```bash
# 로그 생성기 상태 확인
docker-compose logs -f log-generator

# 생성된 로그 파일 확인
ls -la logs/

# 로그 내용 확인 (Windows)
type logs\auth-service.log

# 로그 내용 확인 (Linux/Mac)
tail -f logs/auth-service.log
```

## 🔍 시스템 상태 확인

```bash
# 헬스 체크 실행
./scripts/health-check.sh

# 모든 컨테이너 상태
docker-compose ps

# 특정 서비스 로그
docker-compose logs [service-name]
```

## 🎯 다음 단계

### 로그 검색 및 필터링 (Kibana)

1. **Discover** 탭에서:
   - 시간 범위 선택 (우측 상단)
   - 로그 레벨로 필터링: `level: ERROR`
   - 서비스로 필터링: `service: "auth-service"`
   - 텍스트 검색: `log_message: "database"`

2. **검색 쿼리 예제**:
   ```
   # 에러 로그만 보기
   level: "ERROR"
   
   # 특정 서비스의 경고 이상
   service: "payment-service" AND (level: "WARN" OR level: "ERROR")
   
   # 데이터베이스 관련 로그
   log_message: *database*
   
   # 최근 5분간 에러
   level: "ERROR" AND @timestamp: [now-5m TO now]
   ```

### 커스텀 대시보드 만들기 (Kibana)

1. **Dashboard** 탭으로 이동
2. "Create new dashboard" 클릭
3. "Add visualization" 클릭
4. 시각화 유형 선택 (예: Vertical bar, Pie chart 등)
5. 쿼리 및 집계 설정
6. 저장

### 알림 설정

1. **.env 파일 수정**:
   ```env
   SLACK_WEBHOOK_URL=https://hooks.slack.com/services/YOUR/WEBHOOK/URL
   SLACK_CHANNEL=#alerts
   
   ALERT_EMAIL_TO=your-email@example.com
   ```

2. **시스템 재시작**:
   ```bash
   ./scripts/stop.sh
   ./scripts/start.sh
   ```

3. **알림 테스트**:
   - 로그 생성기가 ERROR 로그를 자동으로 생성
   - AlertManager에서 알림 확인: http://localhost:9093

## 🛠️ 설정 커스터마이징

### 로그 생성 속도 조정

```bash
# docker-compose.yml에서 log-generator 환경 변수 수정
log-generator:
  environment:
    - LOG_INTERVAL=0.5  # 0.5초마다 로그 생성 (기본: 1초)
    - LOG_LEVEL=DEBUG   # 더 많은 로그 생성
```

### 자체 애플리케이션 로그 연동

1. **로그 파일을 logs/ 디렉토리에 복사**:
   ```bash
   cp /path/to/your/app.log logs/
   ```

2. **Logstash가 자동으로 수집**:
   - `logs/*.log` 패턴의 모든 파일을 수집
   - 실시간으로 Elasticsearch에 전송

3. **Kibana에서 확인**:
   - 몇 초 후 Discover에서 로그 확인 가능

## ❓ 문제가 발생했나요?

### 일반적인 문제

**Q: 컨테이너가 시작되지 않아요**
```bash
# 로그 확인
docker-compose logs [service-name]

# 재시작
docker-compose restart [service-name]
```

**Q: Kibana가 "Kibana server is not ready yet"라고 표시해요**
```bash
# Elasticsearch가 준비될 때까지 기다리세요 (1-2분)
# 또는 재시작
docker-compose restart kibana
```

**Q: 메모리 부족 오류가 발생해요**
```bash
# .env 파일에서 메모리 제한 조정
ES_MEM_LIMIT=2g  # 4g → 2g로 줄임
LOGSTASH_MEM_LIMIT=1g  # 2g → 1g로 줄임
```

**Q: 포트 충돌이 발생해요**
```bash
# docker-compose.yml에서 포트 변경
ports:
  - "9201:9200"  # 9200 대신 9201 사용
```

### 더 많은 도움말

- 📖 [트러블슈팅 가이드](TROUBLESHOOTING.md)
- 📖 [상세 문서](README.md)
- 📖 [아키텍처 문서](ARCHITECTURE.md)

## 🧹 시스템 종료

```bash
# 서비스 종료 (데이터 보존)
./scripts/stop.sh

# 서비스 종료 및 모든 데이터 삭제
./scripts/stop.sh --volumes
```

## 📚 추가 학습 자료

### Kibana 쿼리 언어 (KQL)

- [KQL 문법 가이드](https://www.elastic.co/guide/en/kibana/current/kuery-query.html)
- 기본 연산자: `AND`, `OR`, `NOT`
- 와일드카드: `*` (여러 문자), `?` (한 문자)

### Prometheus 쿼리 (PromQL)

```promql
# 로그 처리율
rate(logstash_events_in[5m])

# 에러율
rate(logs{level="ERROR"}[5m]) / rate(logs[5m])

# CPU 사용률
100 - (avg(irate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)
```

### 대시보드 예제

- [Elasticsearch 모니터링 대시보드](https://grafana.com/grafana/dashboards/elasticsearch/)
- [시스템 메트릭 대시보드](https://grafana.com/grafana/dashboards/node-exporter/)

---

## 🎊 축하합니다!

로그 수집 및 분석 시스템이 정상적으로 실행되고 있습니다! 

이제 다음을 할 수 있습니다:
- ✅ 실시간 로그 모니터링
- ✅ 로그 검색 및 분석
- ✅ 시스템 메트릭 시각화
- ✅ 알림 수신

**Happy Logging! 🚀**

---

**문서 버전**: 1.0  
**최종 업데이트**: 2025-10-21

