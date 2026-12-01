<!-- workflow-init: git tv=2 -->
# git 규칙

출처: Pro Git 2판(Contributing to a Project — Commit Guidelines, Rebasing — The Perils of Rebasing), git-commit 문서(--amend), workflow 기준

이 파일은 workflow 플러그인이 관리한다. 고치지 않는다. 프로젝트만의 규칙과 예외는 `.claude/rules/project.md` 같은 다른 파일에 규칙 ID를 들어 쓴다.

## 커밋

- **GIT-001** 빌드나 테스트가 깨진 상태로 커밋하지 않는다. 코드를 바꾼 커밋은 그 전에 CLAUDE.md에 적힌 빌드·테스트 명령을 실행해 통과를 확인한다. 바꾸기 전부터 실패하던 테스트는 이 변경으로 새로 깨진 것이 아니면 커밋을 막지 않고, 그 테스트를 알린다. 명령이 `(미정)`이거나 실행할 수 없어 확인하지 못했으면 확인하지 못한 채 커밋한다는 것을 알린다. 문서만 바꾼 커밋은 확인하지 않는다.
- **GIT-002** 원격에 push된 커밋은 amend·rebase·reset으로 고쳐 쓰지 않고, force push(`--force`, `--force-with-lease`)하지 않는다. 고칠 것이 있으면 새 커밋을 더한다. push됐는지 모르면 `git fetch` 뒤 `git branch -r --contains <커밋>`으로 확인한다. fetch할 수 없어 확인하지 못하면 push된 것으로 본다. 사용자가 그 커밋을 지정해 직접 지시하면 예외로, 지정한 커밋만 고쳐 쓰고 force push는 `--force-with-lease`로 한다.
- **GIT-003** 커밋 제목은 50자 안팎으로 쓰고 끝에 마침표를 찍지 않는다. 설명은 과거형으로 쓰지 않는다. 한국어는 `추가`·`수정`·`바로잡음`처럼 쓰고 `추가했다`·`수정하였음` 같은 과거형을 쓰지 않는다. 영어는 명령형 동사로 시작한다(`add`·`fix`이지 `added`·`fixes`가 아니다). 글자 수는 한글·영문 모두 한 글자를 하나로 세고, 앞의 분류(`feat: `, `[모듈] `)는 넣고 끝의 항목 ID 괄호(`(1.1~1.3)`)는 빼고 센다. 다 담지 못한 내용은 본문에 쓴다. 제목의 형식은 CLAUDE.md에 적힌 커밋 메시지 형식을 따른다.

없앤 규칙: 없음
