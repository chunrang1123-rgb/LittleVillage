# LittleVillage

Godot 4.x / GDScript 기반 PC용 독창적 2D 픽셀 시골 생활·산업·탐험 RPG.

## v0.1.0 — 경작지 확장, 계절 작물과 직업 성장

농업·축산업·임업을 연결하고 가축 8종을 키우며 마을 주문을 납품하는 시골 생활 게임의 플레이 가능한 개발 체험판이다.

### 실행 및 조작

1. GitHub Desktop에서 `develop` 브랜치 선택 → Fetch origin → Pull origin.
2. Godot 4.x 일반 버전으로 기존 `project.godot` 열기.
3. F5로 실행, F8로 종료.

| 키 | 기능 |
|---|---|
| WASD / 방향키 | 이동 |
| Shift | 달리기 |
| 1~0 (숫자패드 포함) | 하단 도구 슬롯 선택 |
| Tab | 세트 A/B 전환 (각 10개 슬롯) |
| B | 도구 배치 편집 (슬롯 선택 → 원하는 도구 클릭) |
| R / 가까운 대상 좌클릭 | 선택한 도구 사용 |
| 마우스 휠 / +, - | 농장 카메라 확대·축소 |
| E | 대상 작업 및 상호작용 |
| F | 심은 작물에 퇴비 적용 |
| Space | 수확할 수 있는 작물·가축·나무의 선택형 숙련 작업 |
| I | 생산 순환 안내 열기/닫기 (안내 중 시뮬레이션 일시 정지) |
| J | 한국어 농장 수첩·보관함·동물·주문 |
| Esc | 설정·안내·일시정지 |
| M | 배경음악 켜기/끄기 |
| K | 수동 저장 |
| L | 수동 불러오기 |

### 도구창과 시작 화면

- 시작 메뉴에서 새로 시작/이어 하기/종료를 선택한다. 새로 시작은 기존 저장 파일을 즉시 지우지 않는다.
- 세트 A 기본 배치: 손, 씨앗, 물뿌리개, 낫, 사료, 수확통, 도끼, 묘목, 비료, 곡괭이.
- 세트 B 기본 배치: 사료기, 퇴비통, 망치, 곡괭이, 손, 빈 칸 5개. 두 세트 모두 자유롭게 변경 가능.
- B에서 슬롯과 도구를 클릭하면 배치가 자동 저장된다. 도구 배치는 게임 저장과 별도인 `user://littlevillage_toolbelt_v1.json`에 저장되며, 재시작 시 A/1번 슬롯부터 시작한다.
- R은 선택된 도구만 적용하며, 대상/상태/재고 조건이 맞지 않으면 자원 소비나 성공 효과가 발생하지 않는다. E는 기존 상황별 상호작용, F는 비료, Space는 숙련 작업으로 유지한다.
- 농장 작업의 스윙, 색상별 파편, 순간 흔들림, 짧은 자체 합성 작업음과 광산의 광물 파편·획득량·전투 수치 표시를 추가했다.
- 농장 이동 가속/감속 및 방향별 얼굴 표현을 추가했다. 휠 또는 +/−로 85~160% 확대·축소한다. 광산은 고정 격자 화면이다.
- 시작 메뉴, 도구창 및 일부 HUD는 한국어다. 농장 표지와 일반 작업 메시지, 생산 안내도 한국어 표현을 확대했다. 일부 내부/오류 메시지는 영문이며 전체 다국어 팩은 후속 작업이다.

### 농장 확장과 계절별 작물

기존 집 앞 4개 경작지에 서쪽 경작지 8개를 추가해 총 **12개**를 쓸 수 있다. 씨앗 상점 가까이에서 E → 씨앗 종류와 수량을 선택해 구매. J 수첩의 씨앗 탭은 어디서나 품종 선택이 가능하며 구매는 상점 근처에서만 가능하다. 선택한 씨앗은 숫자 2 또는 씨앗 슬롯 선택 후 R, 혹은 E로 심는다.

| 작물 | 파종 계절 | 기본 성장시간(초) | 기본 수확량 | 씨앗가 | 판매가(개당) |
|---|---|---:|---:|---:|---:|
| 당근 | 모든 계절 | 5 | 1 | 8 | 16 |
| 봄종나물 | 봄 | 8 | 2 | 12 | 12 |
| 꿀콩 | 여름 | 10 | 3 | 18 | 11 |
| 노을호박 | 가을 | 16 | 1 | 25 | 60 |
| 서리잎채소 | 겨울 | 11 | 2 | 14 | 18 |
| 달빛뿌리 | 봄·가을 | 14 | 2 | 20 | 28 |

작물마다 다른 성장 단계와 픽셀 그림이 있다. 비와 자동 급수 장비는 해당 품종의 성장시간을 적용하며, 계절이 바뀌어도 이미 심은 작물은 유지된다. 퇴비는 주요 작물 +1, 숙련 수확 성공은 주요 생산품 +1. 당근의 기존 날씨별 특수 수확은 유지한다. 씨앗은 계절 외에도 보관용으로 구입할 수 있다. 모든 수치와 품종 이름은 검증용이다.

### 직업 숙련도

| 레벨 | 누적 경험치 | 농업·축산업·임업 | 탐험 |
|---|---:|---|---|
| 1 | 0 | 기본 | 기본 |
| 2 | 20 | 생산시간 15% 단축 | 공격력 +1 |
| 3 | 60 | 주요 생산품 +1 | 광물 +1 |
| 4 | 120 | 생산시간 30% 단축(기본 대비) | 공격력 +2(기본 대비) |
| 5 | 200 | 주요 생산품 +2(기본 대비) | 광물 +2(기본 대비) |

성공한 실제 수확·생산품 수집·벌목·광물 채집에 경험치 1, 수호자 승리에 2를 지급한다. 실패/취소/반복 상호작용은 중복 지급되지 않는다. 생산시간 효과는 새 작업 시작 시, 생산량 효과는 수확 직전 레벨에 적용한다. 기존 시설·장비 보너스와 합산된다. J 수첩 첫 화면의 경험치 및 전체 레벨 칭호를 확인할 수 있다.

### 광산으로 가기

판매소 북쪽 **광산** 입구에서 E → WASD 또는 방향키로 이동 → 광맥·사다리 위에서 E 또는 곡괭이 선택 후 R로 채굴 → Esc 귀환 → J 수첩의 공방에서 제작 → K 저장.
전투는 수호자 칸에서 E 또는 손 도구로 상호작용할 때만 시작한다. 탐험 중 도구창을 공유하며 전투 중 도구창은 숨긴다. 숫자 1 공격, 2 방어, 3 회복, 4 후퇴. 광산에서는 시간이 멈추고 농장으로 돌아와 저장한다.

구리·철·석영과 목재로 자동 급수, 사료 증산, 벌목 장비를 제작한다. 수호자 보상은 추가 채굴용 무지개 곡괭이에 사용한다. [광산 지도 이용법과 제작법](docs/시스템설계/광산과공방.md)

### 첫 번째 산업 순환

1. 집 앞 또는 서쪽 경작지에서 당근 씨앗을 심고 물을 준다. 5초 후 수확한다.
2. 사료 작업대에서 당근 1개를 사료 2개로 전환한다.
3. 젖소 가까이 가서 사료를 준다. 6초 후 우유와 분뇨를 얻는다.
4. 임업 구획 두 곳에 묘목을 심는다. 10초 후 목재 2개와 다시 심을 묘목 1개를 얻는다.
5. 목재 2개로 퇴비 시설을 건설한다. 이어 분뇨 1개로 퇴비 1개를 생산한다.
6. 심은 작물에 F 키로 퇴비를 사용하면 주요 수확량이 1개 증가한다.
7. 목재 2개로 축사 시설을 개선하면 모든 가축의 생산품 수량이 1개씩 증가한다.
8. 동쪽 목장에서 목재로 추가 가축의 우리를 건설한다. 판매소에서 E로 수량 선택 판매 메뉴를 열고, 당근·가축 생산품·목재 등을 판매해 씨앗을 구매한다.

최초 당근 씨앗 4개, 묘목 2개, 코인 16개. 임시 가격은 씨앗 8코인, 당근 16코인, 우유 20코인, 목재 10코인이다. 시간, 수량, 상품 및 그래픽은 모두 검증용이며 최종 밸런스가 아니다.

판매소에서는 6종 기본 작물, 목재, 8종 가축 생산물 및 4종 특수 작물과 구리·철·석영을 원하는 수량만 판매한다. 전량 판매는 별도의 두 번 확인을 거친다. 사료, 묘목, 퇴비, 분뇨는 판매되지 않는다. 시설을 먼저 개선하려면 목재를 판매하기 전에 해당 시설에 사용한다.

### 선택형 숙련 작업

수확 가능 대상 가까이에서 **Space**를 누르면 산업별 미니게임을 시도할 수 있다. 농업은 숫자 맞추기, 축산업은 Space를 눌러 목표 구간에서 놓기, 임업은 이동 표시를 목표 구간에 맞춰 멈추기이다. 성공하면 주요 생산품 +1, 실패해도 기존 생산품 수량을 받는다. Esc로 취소하면 수확 상태와 재고는 변경되지 않으며 E로 일반 수확할 수 있다. 세 미니게임 및 보너스 수량은 테스트용이다.

### 계절·마을 주문

- 7일씩 순환하는 봄·여름·가을·겨울과 날짜별 날씨. 집 앞에서 E를 누르면 다음 날 오전 6시로 이동하고 진행 중인 생산물도 성장한다.
- 비가 오는 날에는 심은 작물에 자동으로 물이 공급된다. 당근 수확 시 조건(봄 비 / 여름 맑음 / 가을 바람 / 겨울 눈)이 맞으면 추가 특수 작물 1개를 얻는다.
- J 수첩의 마을 주문 탭에서 기존 8개 장기 주문 및 계절마다 갱신되는 2개 반복 주문을 납품한다. 영구 주문은 저장당 1회, 계절 주문은 각 7일 계절 구간마다 1회 완료할 수 있다.
- 오리지널 배경음악은 M 또는 설정 메뉴에서 켜고 끌 수 있다.

### Windows 내보내기

원격 테스트 환경에는 Windows용 Godot 내보내기 템플릿이 없어 exe를 생성하거나 실제 Windows에서 검증하지 못했다. PC Godot에서 **Editor > Manage Export Templates**로 사용하는 버전의 템플릿을 설치한 후 **Project > Export > Windows Desktop**의 Export Project를 실행한다. 기본 경로는 `dist/LittleVillage.exe`이며 소스 프로젝트를 직접 F5 실행하는 것도 가능하다. PowerShell 자동화는 `tools/export_windows.ps1` 참조. 외부 배포 전 Windows 실제 플레이와 그래픽·소리·성능을 검증해야 한다.

### 저장

K로 플레이어 위치, 날짜/시간, 소지품, 재화, 작물·나무 성장, 젖소 생산 상태 및 시설 개선 상태를 저장하고 L로 복원한다. v1~v5 저장 파일도 불러올 수 있으며, 기존 네 개 밭은 당근 상태를 유지하고 서쪽 여덟 개 밭은 빈 상태로 확장한다. 새 저장은 품종·선택 씨앗·직업 숙련도·반복 계절 주문을 포함한 v6으로 기록한다. 구버전에서는 v6 저장을 읽지 못하므로 새 저장 전 기존 파일을 별도로 보관할 것을 권장한다. 자동 저장 및 자동 불러오기는 아직 미구현이다.

### 코드

- `scripts/farm_demo.gd`: 화면/입력/이동/충돌/상호작용.
- `scripts/toolbelt.gd`, `scripts/toolbelt_view.gd`: 클라이언트 도구 배치 및 표시/편집.
- `scripts/impact_fx.gd`: 농장 작업 시각·소리 효과.
- `scripts/homestead_progress.gd`: 네 직업 숙련도, 레벨, 보상 검증.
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
godot --headless --path . --script res://tests/calendar_orders_test.gd
godot --headless --path . --script res://tests/book_test.gd
godot --headless --path . --script res://tests/campaign_test.gd
godot --headless --path . --script res://tests/skill_market_test.gd
godot --headless --path . --script res://tests/challenge_test.gd
godot --headless --path . --script res://tests/expedition_test.gd
godot --headless --path . --script res://tests/mine_view_test.gd
godot --headless --path . --script res://tests/mine_loop_test.gd
godot --headless --path . --script res://tests/toolbelt_test.gd
godot --headless --path . --script res://tests/tool_use_test.gd
godot --headless --path . --script res://tests/mine_toolbelt_test.gd
godot --headless --path . --script res://tests/toolbelt_integration_test.gd
godot --headless --path . --script res://tests/crop_catalog_test.gd
godot --headless --path . --script res://tests/homestead_progress_test.gd
godot --headless --path . --script res://tests/farm_book_crop_test.gd
godot --headless --path . --script res://tests/expanded_farm_integration_test.gd
godot --headless --path . --script res://tests/seasonal_orders_test.gd
```

### 검증 결과

Godot 4.8에서 캐시 없는 새 프로젝트 복사본을 검증했다. 초기 import, 실행, 자체 통합 테스트, 개별 스크립트 테스트 23개(총 26개 명령) 모두 종료 코드 0이며 스크립트 오류 로그는 발견되지 않았다. Windows 실제 화면, 소리 및 조작감 검증은 아직 필요하다. 그래픽은 개발용이며 일부 기존 영문 텍스트가 남아 있다.

### 브랜치

- main: 기존 안정 버전 (변경하지 않음)
- develop: 개발 및 검증

### 문서

- [개발 지침](AGENTS.md)
- [개발 관리](docs/개발관리/README.md)
- [완성도 개선 로드맵](docs/개발관리/완성도_개선_로드맵.md)
- [스프린트 009](docs/개발관리/스프린트_009.md)
- [첫 PC 플레이 테스트](docs/개발관리/플레이테스트.md)
- [선택형 숙련 작업과 판매소](docs/시스템설계/숙련작업과판매.md)
- [계절·주문·수첩](docs/시스템설계/계절과마을주문.md)
- [8종 축산 시스템](docs/시스템설계/다종축산.md)
- [산업 기초 순환](docs/시스템설계/산업기초순환.md)
- [기획아이디어](docs/기획아이디어/README.md)

현재는 싱글플레이 검증용이다. 실제 멀티플레이, 낚시와 다이빙, 반려동물 및 야생동물, 추가 미니게임은 아직 미구현이며 기획안은 별도로 보관한다.
