#!/usr/bin/env bash
# workflow-init React·TypeScript 시나리오 샘플 저장소 8개를 만든다.
# 사용: bash tools/init-test/fe-fixtures.sh <기준 디렉토리>
#   <기준 디렉토리>/fixtures/<샘플>에 만든다. Claude Code 세션 scratchpad 밖에 둔다.
#   (scratchpad 안 저장소는 CLAUDE.md·.claude/rules를 읽지 않는다. README `Claude Code 확인 결과`)
# 같은 이름의 디렉토리가 있으면 표시 파일 .wf-fixture가 있을 때만 지우고 다시 만든다.
# 표시 파일이 없으면(이 스크립트가 만들지 않은 디렉토리) 아무것도 지우지 않고 멈춘다.
set -euo pipefail

[ $# -eq 1 ] || { echo "사용: bash $0 <기준 디렉토리>" >&2; exit 2; }
root=$(cd "$(dirname "$0")/../.." && pwd)
mkdir -p "$1/fixtures"
base=$(cd "$1" && pwd)
fx="$base/fixtures"
samples="fe1-boot-vite-ts fe2-cra-js fe3-egov4-react fe4-egov-mixed-react fe5-next fe6-ts-lib fe7-vite-js fe8-upgrade"
old_ref=f2fcbde              # 1.15.0 커밋 (common tv=3). fe8을 이 커밋의 규칙 파일로 깐 상태로 만든다
old_stacks="common git java" # fe8에 깔아 둔 스택
marker=.wf-fixture

# 지우기 전에 모두 확인한다. (하나라도 표시 파일이 없으면 아무것도 지우지 않는다)
for s in $samples; do
  d="$fx/$s"
  if [ -e "$d" ] && [ ! -f "$d/$marker" ]; then
    echo "오류: $d 는 fe-fixtures.sh가 만든 샘플이 아니다 ($marker 없음). 지우지 않고 멈춘다." >&2
    exit 1
  fi
done
old_version=$(git -C "$root" show "$old_ref:plugins/workflow/.claude-plugin/plugin.json" 2>/dev/null \
  | sed -n 's/.*"version": "\([^"]*\)".*/\1/p') || true
for n in $old_stacks; do
  git -C "$root" cat-file -e "$old_ref:plugins/workflow/templates/init/rules/$n.md" 2>/dev/null || old_version=
done
[ -n "$old_version" ] || {
  echo "오류: 저장소에 $old_ref(1.15.0) 커밋의 plugin.json이나 규칙 파일($old_stacks)이 없다. 저장소 이력이 바뀌었으면 old_ref를 1.15.0 커밋으로 고친다." >&2
  exit 1
}

# w <파일> : 표준 입력을 파일로 쓴다 (LF)
w() { mkdir -p "$(dirname "$1")"; cat > "$1"; }
# c <메시지> : 모든 변경을 커밋한다
c() { git add -A && git commit -q -m "$1"; }

start() {
  d="$fx/$1"
  if [ -e "$d" ]; then
    # 표시 파일은 마지막에 지운다. 잠긴 파일 때문에 중간에 실패해도 표시가 남아 다음 실행이 다시 지울 수 있다
    find "$d" -mindepth 1 -maxdepth 1 ! -name "$marker" -exec rm -rf {} +
    rm -rf "$d"
  fi
  mkdir -p "$d"
  cd "$d"
  git init -q -b main
  git config core.autocrlf false
  git config user.name wf-fixture
  git config user.email wf-fixture@example.invalid
  echo "workflow-init 시험 샘플 — tools/init-test/fe-fixtures.sh가 만들었다. 다시 실행하면 지우고 새로 만든다." > "$marker"
}

boot_pom() {
  w pom.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>
  <parent>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-parent</artifactId>
    <version>3.3.5</version>
  </parent>
  <groupId>com.example</groupId>
  <artifactId>demo</artifactId>
  <version>0.0.1-SNAPSHOT</version>
  <dependencies>
    <dependency>
      <groupId>org.springframework.boot</groupId>
      <artifactId>spring-boot-starter-web</artifactId>
    </dependency>
  </dependencies>
  <build>
    <plugins>
      <plugin>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-maven-plugin</artifactId>
      </plugin>
    </plugins>
  </build>
</project>
EOF
  w src/main/java/com/example/demo/DemoApplication.java <<'EOF'
package com.example.demo;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class DemoApplication {
    public static void main(String[] args) {
        SpringApplication.run(DemoApplication.class, args);
    }
}
EOF
}

vite_ts_frontend() {
  w frontend/package.json <<'EOF'
{
  "name": "frontend",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "tsc -b && vite build",
    "lint": "eslint .",
    "test": "vitest run"
  },
  "dependencies": {
    "react": "^18.3.1",
    "react-dom": "^18.3.1"
  },
  "devDependencies": {
    "@types/react": "^18.3.12",
    "@types/react-dom": "^18.3.1",
    "@vitejs/plugin-react": "^4.3.3",
    "typescript": "~5.6.2",
    "vite": "^5.4.10",
    "vitest": "^2.1.4"
  }
}
EOF
  w frontend/tsconfig.json <<'EOF'
{
  "compilerOptions": {
    "target": "ES2020",
    "module": "ESNext",
    "moduleResolution": "bundler",
    "jsx": "react-jsx",
    "strict": true,
    "noEmit": true
  },
  "include": ["src"]
}
EOF
  w frontend/vite.config.ts <<'EOF'
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

export default defineConfig({
  plugins: [react()],
  server: { proxy: { '/api': 'http://localhost:8080' } },
});
EOF
  w frontend/src/vite-env.d.ts <<'EOF'
/// <reference types="vite/client" />
EOF
  w frontend/src/main.tsx <<'EOF'
import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import App from './App';

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <App />
  </StrictMode>,
);
EOF
  w frontend/src/App.tsx <<'EOF'
import { useEffect, useState } from 'react';
import { getNotices, type Notice } from './api/client';

export default function App() {
  const [notices, setNotices] = useState<Notice[]>([]);

  useEffect(() => {
    let ignore = false;
    getNotices().then((list) => {
      if (!ignore) setNotices(list);
    });
    return () => {
      ignore = true;
    };
  }, []);

  return (
    <ul>
      {notices.map((n) => (
        <li key={n.id}>{n.title}</li>
      ))}
    </ul>
  );
}
EOF
  # Claude Code 확인용: JSX 없는 API 모듈
  w frontend/src/api/client.ts <<'EOF'
export interface Notice {
  id: number;
  title: string;
}

export async function getNotices(): Promise<Notice[]> {
  const res = await fetch('/api/notices');
  if (!res.ok) {
    throw new Error(`공지 조회 실패: ${res.status}`);
  }
  return res.json();
}
EOF
}

# fe1·fe8 공통: Spring Boot(Maven) 루트 + frontend/ Vite React TS
boot_vite_base() {
  boot_pom
  c "chore: Spring Boot 프로젝트 생성"
  vite_ts_frontend
  c "feat: frontend Vite React TS 앱 추가"
}

# fe1: Spring Boot(Maven) 루트 + frontend/ Vite React TS
build_fe1() {
  boot_vite_base
  printf '# demo\n\nSpring Boot API + frontend/ React 화면\n' | w README.md
  c "docs: README 추가"
}

# fe2: CRA React JS 단독 (루트 package.json)
build_fe2() {
  w package.json <<'EOF'
{
  "name": "cra-app",
  "private": true,
  "dependencies": {
    "react": "^18.3.1",
    "react-dom": "^18.3.1",
    "react-scripts": "5.0.1"
  },
  "scripts": {
    "start": "react-scripts start",
    "build": "react-scripts build",
    "test": "react-scripts test"
  }
}
EOF
  w public/index.html <<'EOF'
<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><title>cra-app</title></head><body><div id="root"></div></body></html>
EOF
  w src/index.js <<'EOF'
import React from 'react';
import ReactDOM from 'react-dom/client';
import App from './App';

ReactDOM.createRoot(document.getElementById('root')).render(<App />);
EOF
  c "chore: Create React App 프로젝트 생성"
  w src/App.js <<'EOF'
import Header from './components/Header';

function App() {
  return (
    <div>
      <Header title="게시판" />
      <main>목록</main>
    </div>
  );
}

export default App;
EOF
  # Claude Code 확인용: CRA .js 컴포넌트
  w src/components/Header.js <<'EOF'
function Header({ title }) {
  return (
    <header>
      <h1>{title}</h1>
    </header>
  );
}

export default Header;
EOF
  c "feat: 헤더 컴포넌트 추가"
  printf '# cra-app\n' | w README.md
  c "docs: README 추가"
}

# fe3: eGovFrame 4.x + JSP + MyBatis + frontend/ React
build_fe3() {
  w pom.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>
  <groupId>egovframework</groupId>
  <artifactId>sample-web</artifactId>
  <packaging>war</packaging>
  <version>1.0.0</version>
  <properties>
    <org.egovframe.rte.version>4.3.0</org.egovframe.rte.version>
  </properties>
  <dependencies>
    <dependency>
      <groupId>org.egovframe.rte</groupId>
      <artifactId>org.egovframe.rte.ptl.mvc</artifactId>
      <version>${org.egovframe.rte.version}</version>
    </dependency>
    <dependency>
      <groupId>org.egovframe.rte</groupId>
      <artifactId>org.egovframe.rte.psl.dataaccess</artifactId>
      <version>${org.egovframe.rte.version}</version>
    </dependency>
    <dependency>
      <groupId>org.mybatis</groupId>
      <artifactId>mybatis</artifactId>
      <version>3.5.16</version>
    </dependency>
    <dependency>
      <groupId>org.mybatis</groupId>
      <artifactId>mybatis-spring</artifactId>
      <version>2.1.2</version>
    </dependency>
    <dependency>
      <groupId>javax.servlet</groupId>
      <artifactId>jstl</artifactId>
      <version>1.2</version>
    </dependency>
  </dependencies>
</project>
EOF
  w src/main/java/egovframework/example/sample/service/impl/SampleMapper.java <<'EOF'
package egovframework.example.sample.service.impl;

import java.util.List;
import org.egovframe.rte.psl.dataaccess.mapper.Mapper;

@Mapper("sampleMapper")
public interface SampleMapper {
    List<?> selectSampleList(SampleVO vo) throws Exception;
}
EOF
  w src/main/java/egovframework/example/sample/service/impl/SampleVO.java <<'EOF'
package egovframework.example.sample.service.impl;

public class SampleVO {
    private String searchKeyword;

    public String getSearchKeyword() { return searchKeyword; }
    public void setSearchKeyword(String searchKeyword) { this.searchKeyword = searchKeyword; }
}
EOF
  w src/main/resources/egovframework/sqlmap/example/mappers/SampleMapper.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE mapper PUBLIC "-//mybatis.org//DTD Mapper 3.0//EN" "http://mybatis.org/dtd/mybatis-3-mapper.dtd">
<mapper namespace="egovframework.example.sample.service.impl.SampleMapper">
  <select id="selectSampleList" resultType="egovMap">
    SELECT ID, NAME FROM SAMPLE WHERE NAME LIKE CONCAT('%', #{searchKeyword}, '%')
  </select>
</mapper>
EOF
  c "chore: eGovFrame 4.x 웹 프로젝트 생성"
  w src/main/webapp/WEB-INF/jsp/egovframework/example/sample/egovSampleList.jsp <<'EOF'
<%@ page contentType="text/html; charset=utf-8" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<!DOCTYPE html>
<html>
<head>
  <title>샘플 목록</title>
  <script src="<c:url value='/js/jquery-3.7.1.min.js'/>"></script>
  <script src="<c:url value='/js/legacy.js'/>"></script>
</head>
<body>
  <input type="text" id="searchKeyword" />
  <button type="button" id="btnSearch">검색</button>
  <ul id="sampleList">
    <c:forEach var="row" items="${resultList}">
      <li><c:out value="${row.name}"/></li>
    </c:forEach>
  </ul>
</body>
</html>
EOF
  # Claude Code 확인용: JSP 화면용 jQuery 스크립트
  w src/main/webapp/js/legacy.js <<'EOF'
$(function () {
  $('#btnSearch').on('click', function () {
    var keyword = $('#searchKeyword').val();
    $.get('/sample/list.do', { searchKeyword: keyword }, function (rows) {
      var $list = $('#sampleList').empty();
      $.each(rows, function (i, row) {
        $('<li>').text(row.name).appendTo($list);
      });
    });
  });
});
EOF
  c "feat: 샘플 목록 화면과 검색 스크립트 추가"
  w frontend/package.json <<'EOF'
{
  "name": "admin-frontend",
  "private": true,
  "scripts": {
    "dev": "vite",
    "build": "vite build"
  },
  "dependencies": {
    "react": "^18.3.1",
    "react-dom": "^18.3.1"
  },
  "devDependencies": {
    "@vitejs/plugin-react": "^4.3.3",
    "vite": "^5.4.10"
  }
}
EOF
  w frontend/src/main.jsx <<'EOF'
import { createRoot } from 'react-dom/client';

function App() {
  return <h1>관리자</h1>;
}

createRoot(document.getElementById('root')).render(<App />);
EOF
  c "feat: 관리자 화면 frontend React 앱 추가"
}

# fe4: eGovFrame 3.x·4.x 혼재 + frontend/ React
build_fe4() {
  w pom.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>
  <groupId>egovframework</groupId>
  <artifactId>migrating-web</artifactId>
  <packaging>war</packaging>
  <version>1.0.0</version>
  <dependencies>
    <dependency>
      <groupId>org.egovframe.rte</groupId>
      <artifactId>org.egovframe.rte.fdl.cmmn</artifactId>
      <version>4.2.0</version>
    </dependency>
    <dependency>
      <groupId>org.egovframe.rte</groupId>
      <artifactId>org.egovframe.rte.ptl.mvc</artifactId>
      <version>4.2.0</version>
    </dependency>
    <dependency>
      <groupId>org.mybatis</groupId>
      <artifactId>mybatis</artifactId>
      <version>3.5.16</version>
    </dependency>
  </dependencies>
</project>
EOF
  c "chore: 실행환경 의존성을 4.2로 올림"
  w src/main/java/egovframework/example/board/service/impl/BoardServiceImpl.java <<'EOF'
package egovframework.example.board.service.impl;

import egovframework.rte.fdl.cmmn.EgovAbstractServiceImpl;

public class BoardServiceImpl extends EgovAbstractServiceImpl {
    // 3.x에서 옮겨 온 코드. 아직 import를 바꾸지 않았다.
}
EOF
  c "feat: 게시판 서비스 이관 (3.x 코드)"
  w frontend/package.json <<'EOF'
{
  "name": "board-frontend",
  "private": true,
  "scripts": {
    "dev": "vite"
  },
  "dependencies": {
    "react": "^18.3.1",
    "react-dom": "^18.3.1"
  },
  "devDependencies": {
    "vite": "^5.4.10"
  }
}
EOF
  w frontend/src/main.jsx <<'EOF'
import { createRoot } from 'react-dom/client';

createRoot(document.getElementById('root')).render(<h1>게시판</h1>);
EOF
  c "feat: 게시판 frontend React 앱 추가"
}

# fe5: Next.js
build_fe5() {
  w package.json <<'EOF'
{
  "name": "next-app",
  "private": true,
  "scripts": {
    "dev": "next dev",
    "build": "next build",
    "start": "next start",
    "lint": "next lint"
  },
  "dependencies": {
    "next": "15.0.3",
    "react": "^18.3.1",
    "react-dom": "^18.3.1"
  },
  "devDependencies": {
    "@types/react": "^18.3.12",
    "typescript": "~5.6.2"
  }
}
EOF
  w tsconfig.json <<'EOF'
{
  "compilerOptions": {
    "target": "ES2020",
    "lib": ["dom", "esnext"],
    "jsx": "preserve",
    "strict": true,
    "module": "esnext",
    "moduleResolution": "bundler",
    "noEmit": true
  },
  "include": ["**/*.ts", "**/*.tsx"]
}
EOF
  w next.config.mjs <<'EOF'
/** @type {import('next').NextConfig} */
const nextConfig = {};

export default nextConfig;
EOF
  c "chore: Next.js 프로젝트 생성"
  w app/layout.tsx <<'EOF'
export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="ko">
      <body>{children}</body>
    </html>
  );
}
EOF
  w app/page.tsx <<'EOF'
export default function Page() {
  return <h1>홈</h1>;
}
EOF
  c "feat: 홈 화면 추가"
}

# fe6: React 없는 TS (Node 라이브러리)
build_fe6() {
  w package.json <<'EOF'
{
  "name": "ts-lib",
  "version": "0.1.0",
  "main": "dist/index.js",
  "types": "dist/index.d.ts",
  "scripts": {
    "build": "tsc",
    "test": "node --test dist/"
  },
  "devDependencies": {
    "typescript": "~5.6.2"
  }
}
EOF
  w tsconfig.json <<'EOF'
{
  "compilerOptions": {
    "target": "ES2020",
    "module": "commonjs",
    "declaration": true,
    "outDir": "dist",
    "strict": true
  },
  "include": ["src"]
}
EOF
  c "chore: TypeScript 라이브러리 프로젝트 생성"
  w src/types.d.ts <<'EOF'
declare module 'legacy-config' {
  const value: Record<string, string>;
  export default value;
}
EOF
  w src/index.ts <<'EOF'
export function slugify(text: string): string {
  return text
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '');
}
EOF
  c "feat: slugify 함수 추가"
}

# fe7: vite.config.ts만 있는 JS 앱
build_fe7() {
  w package.json <<'EOF'
{
  "name": "vite-js",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "vite build"
  },
  "dependencies": {
    "react": "^18.3.1",
    "react-dom": "^18.3.1"
  },
  "devDependencies": {
    "@vitejs/plugin-react": "^4.3.3",
    "vite": "^5.4.10"
  }
}
EOF
  w tsconfig.json <<'EOF'
{
  "files": [],
  "references": [{ "path": "./tsconfig.node.json" }]
}
EOF
  w tsconfig.node.json <<'EOF'
{
  "compilerOptions": { "module": "ESNext", "moduleResolution": "bundler", "noEmit": true },
  "include": ["vite.config.ts"]
}
EOF
  w vite.config.ts <<'EOF'
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

export default defineConfig({ plugins: [react()] });
EOF
  c "chore: Vite React 프로젝트 생성"
  w src/env.d.ts <<'EOF'
/// <reference types="vite/client" />
EOF
  w src/main.jsx <<'EOF'
import { createRoot } from 'react-dom/client';
import App from './App';

createRoot(document.getElementById('root')).render(<App />);
EOF
  w src/App.jsx <<'EOF'
export default function App() {
  return <h1>할 일</h1>;
}
EOF
  c "feat: 첫 화면 추가"
}

# fe8: fe1 구조에 1.15.0으로 깐 상태 (common tv=3)
build_fe8() {
  boot_vite_base
  for n in $old_stacks; do
    git -C "$root" show "$old_ref:plugins/workflow/templates/init/rules/$n.md" | w ".claude/rules/workflow/$n.md"
  done
  printf '%s\n' '# workflow-init이 쓴다. 끈 스택을 다시 켜려면 off에서 지운 뒤 /workflow:workflow-init을 실행한다.' \
    "version: \"$old_version\"" 'stacks:' "  on: [${old_stacks// /, }]" '  off: []' | w .claude/workflow-init.yaml
  w CLAUDE.md <<'EOF'
## 명령

- 빌드: `mvn package`
- 테스트: `mvn test`
- 단일 테스트: `mvn -Dtest=<클래스>#<메서드> test`
- lint: (미정)
- 로컬 실행: `mvn spring-boot:run`

## git

- 브랜치: `<type>/<summary>` — type은 feature, fix, refactor, docs, chore 중 하나, summary는 영문 소문자 kebab-case
- 커밋 메시지: Conventional Commits `<type>(<scope>): <설명>` — type은 feat, fix, refactor, docs, test, chore 중 하나. scope는 생략할 수 있고 설명은 한국어로 써도 된다
EOF
  c "docs: workflow-init 규칙 적용"
}

for s in $samples; do
  start "$s"
  "build_${s%%-*}"
  echo "만듦 $fx/$s ($(git -C "$fx/$s" rev-list --count HEAD) 커밋)"
done
