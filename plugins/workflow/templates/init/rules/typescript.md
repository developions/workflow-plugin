---
paths:
  - "**/*.{ts,tsx,mts,cts}"
---
<!-- workflow-init: typescript tv=1 -->
# TypeScript 규칙

출처: TypeScript Handbook(Narrowing, Everyday Types: Type Assertions·Non-null Assertion Operator), TypeScript 3.9 Release Notes(`// @ts-expect-error` Comments), TSConfig Reference(strict), Google TypeScript Style Guide(any Type, Type and non-nullability assertions), typescript-eslint(ban-ts-comment, no-floating-promises), workflow 기준

이 파일은 workflow 플러그인이 관리한다. 고치지 않는다. 프로젝트만의 규칙과 예외는 `.claude/rules/project.md` 같은 다른 파일에 규칙 ID를 들어 쓴다. 타입 표기 방식(`type`과 `interface`, 반환 타입을 적을지)은 이 파일에서 정하지 않고 같은 프로젝트의 기존 코드를 따른다.

## 타입과 검사

- **TYPESCRIPT-001** 외부 데이터(API 응답, 브라우저 저장소 값, URL 파라미터)는 공통 경계(API 클라이언트, 저장소 읽기 함수 등)에서 스키마 검증이나 타입 가드로 확인한 뒤 쓴다. `as`, `any`, non-null 단언(`!`)으로 확인을 대신하지 않고, 확인하기 전의 값은 `unknown`으로 받는다. 이미 확인한 경계의 결과는 다시 확인하지 않는다. (TS Handbook: Narrowing·Type Assertions·Non-null Assertion, Google TS Style Guide: any·assertions)
  - 좋은 예: `const data: unknown = await res.json(); if (!isUser(data)) throw new Error(...)` / 나쁜 예: `const user = (await res.json()) as User`
- **TYPESCRIPT-002** `@ts-ignore`·`@ts-nocheck`를 쓰지 않는다. 타입 오류를 꼭 눌러야 하면 `@ts-expect-error` 뒤에 이유를 적는다. (typescript-eslint ban-ts-comment, TS 3.9 Release Notes)
- **TYPESCRIPT-003** `tsconfig`에 켜져 있는 검사 옵션(`strict`와 그 계열 옵션)을 끄거나 완화하지 않는다. 꺼져 있는 옵션을 켜라고 요구하지도 않는다. (TSConfig Reference: strict)
- **TYPESCRIPT-004** Promise를 버리지 않는다. `await`, `return`, `.catch` 중 하나로 처리한다. 앞에 `void`만 붙이는 것은 처리한 것이 아니다. (typescript-eslint no-floating-promises)

없앤 규칙: 없음
