# CUSTOM_script

Zephyr 설정 파일(Kconfig, DTS 등)을 커스터마이징하여 관리하는 디렉토리입니다.
매번 원본 파일을 직접 수정하는 번거로움과 누락 등 휴먼 에러를 방지하기 위해,
수정할 파일을 이곳에 모아두고 셸스크립트로 원본 위치에 적용합니다.

---

## 디렉토리 구조

```
CUSTOM_script/
├── readme.md
├── apply.sh               ← 커스텀 파일 적용
├── restore.sh             ← 원본 파일 원복
├── copy_example.sh        ← 예제 프로젝트 복사
├── clock_custom/          ← 클럭 설정 관련
│   ├── soc+arm+mps2+Kconfig.defconfig
│   └── boards+arm+mps2+mps2_an521-common.dtsi
├── sram_custom/           ← SRAM 주소/크기 설정 관련
├── examples/              ← 예제 프로젝트 보관
│   ├── cpu_bench/         ← CPU 벤치마크
│   └── mem_probe/         ← SRAM 접근 검증
└── backup/                ← apply 시 자동 생성, restore 완료 시 자동 삭제

zephyrproject/
├── zephyr/
│   ├── boards/arm/mps2/   ← 원본 파일 위치 (apply/restore 대상)
│   ├── soc/arm/mps2/      ← 원본 파일 위치 (apply/restore 대상)
│   └── samples/basic/     ← 예제 복사 위치 (copy_example 대상)
└── ...
```

> **유의사항**: `CUSTOM_script/`와 `zephyrproject/`는 반드시 **같은 상위 디렉토리**에
> 위치해야 합니다. 스크립트 내부에서 `$SCRIPT_DIR/../zephyrproject/zephyr` 경로로
> 원본 파일을 참조하기 때문입니다.

---

## 사용법

### 적용 (apply.sh)

```bash
./apply.sh <카테고리>
./apply.sh clock_custom
```

동작 순서:
1. `backup/` 폴더에 원본 파일 안전 복사 (만일의 사태 방지)
2. 원본 파일 이름 끝에 `.txt` 추가 (빌드에 영향 없도록)
3. 커스텀 파일을 원본 위치에 복사

```
[SAFE]   원본 → backup/boards+arm+mps2+mps2_an521-common.dtsi
[BACKUP] 원본 → 원본.txt
[APPLY]  커스텀 파일 → 원본 위치
```

> 이미 적용된 상태(`.txt` 백업 존재)이면 해당 파일은 SKIP합니다.

### 원복 (restore.sh)

```bash
./restore.sh <카테고리>
./restore.sh clock_custom
```

동작 순서:
1. 복원 대상 파일 수를 사전 집계
2. 복사했던 커스텀 파일 삭제
3. `.txt` 백업에서 확장자 제거하여 원복
4. 모든 파일이 정상 복원되면 `backup/` 폴더 자동 삭제

```
복원 대상: 2개 파일

[DELETE]  커스텀 파일 삭제
[RESTORE] 원본.txt → 원본

완료: 2/2개 파일 원복됨 — backup 폴더 삭제됨
```

> 복원 수가 불일치하면 `backup/` 폴더를 유지하고 실패한 파일 이름을 출력합니다.

### 예제 복사 (copy_example.sh)

```bash
./copy_example.sh <예제이름>
./copy_example.sh cpu_bench
```

동작 순서:
1. `examples/` 폴더에서 `zephyrproject/zephyr/samples/basic/` 아래로 복사
2. 이미 존재하면 SKIP
3. 빌드 명령어 예시 출력

```
[COPY] .../examples/cpu_bench → .../zephyr/samples/basic/cpu_bench

===== Build command =====

  west build -b mps2/an521/cpu0 zephyr/samples/basic/cpu_bench --pristine
```

사용 가능한 예제:

| 예제 | 설명 |
|------|------|
| `cpu_bench` | 고정 반복 실행시간 측정 (CPU 벤치마크) |
| `mem_probe` | SRAM 접근 가능 범위 및 aliasing 검증 |

---

## 파일 이름 규칙

원본 파일의 경로를 `+` 구분자로 연결하여 파일 이름에 포함합니다.

```
원본 경로:  zephyrproject/zephyr/soc/arm/mps2/Kconfig.defconfig
커스텀 이름: soc+arm+mps2+Kconfig.defconfig
```

### 규칙

1. `zephyrproject/zephyr/` 이하의 경로에서 디렉토리 구분자 `/`를 `+`로 치환
2. 파일 이름 자체는 원본 그대로 유지

### `+`를 사용하는 이유

- 원본 파일명에 사용된 `_`, `-`, `.`과 확실히 구분됨
- 셸에서 이스케이프 불필요 (안전한 문자)
- 파일 이름만으로 원본 위치를 즉시 파악 가능

### 예시

| 원본 경로 | 커스텀 파일 이름 |
|-----------|-----------------|
| `soc/arm/mps2/Kconfig.defconfig` | `soc+arm+mps2+Kconfig.defconfig` |
| `boards/arm/mps2/mps2_an521-common.dtsi` | `boards+arm+mps2+mps2_an521-common.dtsi` |
