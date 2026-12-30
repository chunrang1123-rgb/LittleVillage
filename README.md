# LittleVillage

Godot 4.x / GDScript 기반 PC용 독창적 2D 픽셀 시골 생활·산업·탐험 RPG.

## v0.0.5 — 8종 축산업과 산업 순환

농업·축산업·임업을 연결하고 가축 8종을 운영하며 목재로 새로운 우리를 건설하는 시골 생활 게임의 개발 버전이다.

### 실행 및 조작

1. GitHub Desktop에서 `develop` 브랜치 선택 → Fetch origin → Pull origin.
2. Godot 4.x 일반 버전으로 기존 `project.godot` 열기.
3. F5로 실행, F8로 종료.

| 키 | 기능 |
|---|---|
| WASD / 방향키 | 이동 |
| Shift | 달리기 |
| E | 대상 작업 및 상호작용 |
| F | 심은 작물에 퇴비 적용 |
| I | 생산 순환 안내 열기/닫기 (안내 중 시뮬레이션 일시 정지) |
| K | 수동 저장 |
| L | 수동 불러오기 |

### 첫 번째 산업 순환

1. 네 개의 농업 구획에서 당근 씨앗을 심고 물을 준다. 5초 후 수확한다.
2. 사료 작업대에서 당근 1개를 사료 2개로 전환한다.
3. 젖소 가까이 가서 사료를 준다. 6초 후 우유와 분뇨를 얻는다.
4. 임업 구획 두 곳에 묘목을 심는다. 10초 후 목재 2개와 다시 심을 묘목 1개를 얻는다.
5. 목재 2개로 퇴비 시설을 건설한다. 이어 분뇨 1개로 퇴비 1개를 생산한다.
6. 심은 작물에 F 키로 퇴비를 사용하면 수확량이 1개에서 2개로 증가한다.
7. 목재 2개로 축사 시설을 개선하면 모든 가축의 생산품 수량이 1개씩 증가한다.
8. 동쪽 목장에서 목재로 추가 가축의 우리를 건설한다. 판매소에서 당근, 가축 생산품, 목재를 팔고 씨앗을 구매한다.

최초 당근 씨앗 4개, 묘목 2개, 코인 16개. 임시 가격은 씨앗 8코인, 당근 16코인, 우유 20코인, 목재 10코인이다. 시간, 수량, 상품 및 그래픽은 모두 검증용이며 최종 밸런스가 아니다.

상점은 당근, 목재 및 8종 가축 생산물을 모두 판매한다. 사료, 묘목, 퇴비, 분뇨는 판매되지 않는다. 시설을 먼저 개선하려면 목재를 판매하기 전에 해당 시설에 사용한다.

### 저장

K로 플레이어 위치, 날짜/시간, 소지품, 재화, 작물·나무 성장, 젖소 생산 상태 및 시설 개선 상태를 저장하고 L로 복원한다. v1·v2 저장 파일도 불러올 수 있으며, 새 저장은 가축별 소유 및 진행 상태를 포함한 v3로 기록한다. 구버전에서는 v3 저장을 읽지 못하므로 기존 저장본 보존에 유의한다. 자동 저장 및 자동 불러오기는 아직 미구현이다.

### 코드

- `scripts/farm_demo.gd`: 화면/입력/이동/충돌/상호작용.
- `scripts/game_state.gd`: 아이템·재화·시간·세 산업 생산 규칙 및 스냅샷 검증.
- `scripts/save_store.gd`: 버전 관리형 JSON 저장 및 복원.
- `tests/`: 자동 테스트.

### 검증 명령

```bash
godot --headless --path . --editor --import
godot --headless --path . --quit-after 120
godot --headless --path . -- --self-test
godot --headless --path . --script res://tests/state_test.gd
godot --headless --path . --script res://tests/industry_test.gd
godot --headless --path . --script res://tests/save_test.gd
godot --headless --path . --script res://tests/accessibility_test.gd
godot --headless --path . --script res://tests/livestock_test.gd
godot --headless --path . --script res://tests/progression_test.gd
```

### 검증 결과

Godot 4.8에서 캐시 없는 새 프로젝트 복사본으로 위 9개 명령을 모두 실행해 통과했다. Windows 실제 화면과 키보드 조작감 검증은 아직 필요하며, 현재 그래픽과 영어 HUD는 임시이다.

### 브랜치

- main: 기존 안정 버전 (변경하지 않음)
- develop: 개발 및 검증

### 문서

- [개발 지침](AGENTS.md)
- [개발 관리](docs/개발관리/README.md)
- [8종 축산 시스템](docs/시스템설계/다종축산.md)
- [산업 기초 순환](docs/시스템설계/산업기초순환.md)
- [기획아이디어](docs/기획아이디어/README.md)

현재는 싱글플레이 검증용이다. 실제 멀티플레이, 계절/날씨 변화, 탐험 및 생활, 턴제 전투, 반려동물 및 야생동물, 미니게임은 아직 미구현이며 기획안은 별도로 보관한다.
