# LittleVillage

Godot 4.x / GDScript 기반 PC용 독창적 2D 픽셀 시골 생활·산업·탐험 RPG.

## v0.0.2 — 개발 프로토타입

이동, 달리기, 카메라, 나무·연못·건물 충돌 및 작은 농업 경제 순환을 테스트할 수 있다. 모든 아트는 임시 오리지널 픽셀 도형이며 현재 UI는 임시 영어 안내이다.

### 실행
1. GitHub Desktop에서 `develop` 브랜치 선택, Fetch origin, Pull origin.
2. Godot 4.x 일반 버전에서 `project.godot` 열기.
3. F5로 실행, F8로 종료.

| 키 | 기능 |
|---|---|
| WASD / 방향키 | 이동 |
| Shift | 달리기 |
| E | 가까운 대상과 상호작용 |

밭 4곳에 접근하여 E로 씨앗 심기 → 다시 E로 물주기 → 5초 후 E로 수확한다. 주황색 판매 상자에서 E로 당근을 모두 판매하고 초록색 씨앗 상자에서 E로 씨앗을 구매한다. 최초 씨앗 4개, 코인 16개. 테스트 가격: 씨앗 8코인, 당근 16코인. 시간·가격·작물은 게임 밸런스 확정값이 아니다.

### 검증
```bash
godot --headless --path . --editor --import
godot --headless --path . --quit-after 120
godot --headless --path . -- --self-test
```

Godot 4.8에서 헤드리스 가져오기·실행과 자동 로직 테스트 통과. Windows의 그래픽 표시와 키보드 체감은 별도 플레이 검증 필요.

### 브랜치
- main: 기존 안정 버전 (이번 작업에서 변경하지 않음)
- develop: 개발 및 검증

### 문서
- [개발 지침](AGENTS.md)
- [개발 관리](docs/개발관리/README.md)
- [기획아이디어](docs/기획아이디어/README.md)

현재는 싱글플레이 테스트이며 저장, 실제 시간·계절, 가축, 임업, 생활, 전투, 반려동물, 야생동물 이벤트, 미니게임, 멀티플레이는 구현 전이다. 미확정 기획은 승인 전 자동 반영하지 않는다.
