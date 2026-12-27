---
name: was
description: 프로젝트별 로컬 WAS(Tomcat, Spring Boot, Node 등)를 등록·생성·빌드·배포·기동·중지하고 목록과 상태를 보여 준다 (Linux·WSL 전용). Use this skill whenever the user wants to start, stop, restart, build, deploy, create, register or list a local application server, check which port it uses, or read its logs, even if they never say "WAS" — e.g. "WAS 띄워/내려/재기동해", "서버 실행해", "톰캣 새로 만들어", "이 브랜치로 배포해", "WAS 목록", "어떤 포트 쓰고 있어", "서버 로그 봐", "/was". Also use it when a branch or git worktree needs its own server. Do not use it for deploying to production or remote servers.
---

# Local WAS management

Do everything through `scripts/was.py`. It handles process identification, port allocation and swapping deployments, so do not combine `catalina.sh`, `kill` or `unzip` by hand: that can take down another instance or leave the registry out of step with reality.

```bash
python3 <this skill's directory>/scripts/was.py <command>
```

## Language

- These instructions are in English, but **everything shown to the user is Korean**, in the polite 합니다체 style: questions, notices, status tables, error explanations and the final report. Text you write into project files such as `CLAUDE.md` is Korean too, unless that file is in another language.
- The script prints Korean. Strings in backticks below that contain Korean (statuses, version markers) are its literal output; match and quote them as they are. Leave commands, paths, options and log lines untranslated.

## Requirements and project rules

- Needs Linux (including WSL) and Python 3.9 or later. On any other OS the script prints a notice and exits. Then tell the user WSL is required, and ask whether to start the server with the project's own run command instead, without this skill.
- Rules that differ per project (JVM options, settings to change on deploy, naming, worktree location) are not in this document. Look for them in that project's `CLAUDE.md` and in memory. When found, they take precedence over the defaults below.

## Commands

| Task | Command |
|---|---|
| List with status | `list [--project P]` |
| Details and problem check | `show [target]` |
| Find unregistered Tomcats | `scan` |
| Register an existing Tomcat | `add tomcat --project P --name N --base DIR --source DIR [--build CMD --artifact WAR --set …]` |
| Register any other server | `add cmd --project P --name N --cwd DIR --cmd CMD [--port N --build CMD --env K=V]` |
| Create a new Tomcat | `create --project P --name BRANCH --source DIR [--from EXISTING_TARGET] [--opts JVM_OPTIONS]` |
| Edit a registration | `set target [--java-home, --port, --build, --artifact, --set, --unset …]` |
| Start, stop, restart | `start` / `stop` / `restart [target]` |
| Build, deploy | `build` / `deploy [target]` |
| Build → deploy → restart | `up [target]` |
| Apply view files only | `sync [target]`, preview with `-n` |
| Logs | `logs [target] [-n 200]`, app startup errors `--app`, build log `--build-log` |
| Disk usage, remove the previous deployment | `clean [target]` (shows only), `clean target --yes` (deletes) |
| Unregister | `remove target` (keeps the files) |

**Target** is `project/name` (e.g. `shop/main`). A name, or part of one, is enough if it matches exactly one WAS. If omitted, the WAS whose source is the current directory is used. If the script fails because several match, do not pick one yourself; ask the user.

## Interpreting requests

- **Only `/was` (or `/was:was` from the plugin)** → run `list` and show the status as a table. Include the URL of each running server.
- **"띄워", "실행해" (start it)** → `start`. This only starts what is already deployed.
- **"반영해서 띄워", "빌드해서 띄워" (apply/build, then start), or checking a change to Java code** → `up`. If the build fails, the running server is left as it was.
- **Before a restart**, check what is deployed. If the `소스 브랜치` and `배포본` columns of `list` differ, old code will come up, so tell the user.
  - `배포본` is the commit at build time. `+수정` means the build included uncommitted changes, `+sync` means view files were copied in after the deploy, and `커밋불명` means the artifact was built outside this skill.
  - For the `cmd` type it is the code as of the last start: the build-time commit if there is a build command, otherwise the source at start time.
- **Port shown as `3000→3001`** → registered as 3000 but actually running on 3001. Give the user the URL with the actual port, and ask which side to fix, the registration or the server.
- **Only JSP, JS or CSS changed** → `sync`, with no restart. If Java, XML or properties files changed, use `up`.
  - If more files differ than expected (after switching branches, for example), check with `sync -n` and recommend `up`. Files deleted from the source disappear only with `up`.
- **Status `기동실패`** → Tomcat is up but the application is dead. Find the cause with `logs target --app`, fix it, then `restart`.
- **`clean --yes` cannot be undone.** First show the result of `clean target` (size, and files that exist only in the previous deployment), and run it only after the user confirms.
- `build` and `up` can take several minutes. Run them with Bash `run_in_background` so a timeout does not cut them off.
- On failure, find the cause in the printed log and report it. If the fix changes a JDK path, a port or a configuration file, propose it before doing it.

## Registering a new project

Verify the values before registering; do not guess them.

1. Find the build command, artifact path, JDK version and JVM options in the project's `CLAUDE.md`, memory, and `pom.xml`, `build.gradle` or `package.json`.
2. Check whether the deployment has path settings that must change (such as absolute paths in properties files), and register them with `--set`.
3. Ask the user only for what you could not find.
4. Register an existing Tomcat with `add tomcat`; if there is none, use `create`.
   - `create` unpacks the highest version of `apache-tomcat-<version>.tar.gz` in `~/was/tomcat/base/`. Use `--archive` to choose a specific file.
   - If the file is missing or another version is needed, confirm the version that suits the project with the user, then download both the `.tar.gz` and its `.sha512` from the official Apache distribution site into that directory. The script verifies the archive when the `.sha512` is present.
5. Run `show` and confirm that `problems` is empty.
6. If you discovered values that teammates need too (build command, JVM options, `--set` entries), offer to write them in the project's `CLAUDE.md`. Never write secrets there.

`--set 'path/in/deployment:key=value'` changes **only the deployed copy** during `deploy`, so the source tracked by git stays clean. The value may use `{app}` (webapps/ROOT), `{base}` (the instance), `{source}` and `{home}`. Only properties files with `key=value` lines are supported.

## Tool versions (mise)

Skip this section if `mise` is not installed; the tools in the current environment and the registered JDK are used.

Builds follow the `mise` configuration (tool versions and `[env]`) of the source directory, and starting a `cmd` type follows that of its `--cwd` directory. Without one, the global versions are used.

- The registered JDK takes precedence. Tomcat uses `JAVA_HOME` from `bin/setenv.sh` for both building and starting, so to change the JDK, change both `mise` and `set target --java-home`.
- If an error says a tool is not installed or the configuration is not trusted, show the user the configuration, and run `mise install` or `mise trust` only after they confirm.
- Personal settings go in `mise.local.toml` (`mise use --env local tool@version`). Keep that file out of git. It does not follow into a worktree, so copy it from the original checkout when creating one.

## Adding a worktree together with its WAS

1. If the branch is not decided, show recent branches with `git for-each-ref --sort=-committerdate refs/remotes/origin` and ask.
2. Run `GIT_TERMINAL_PROMPT=0 git fetch origin`. If authentication fails, continue with the remote information already fetched, but say it may be out of date and suggest that the user run `! git -C <repository> fetch` themselves.
3. Create the worktree.
   - Location: follow the project's rule. If there is none, use the place where `git worktree list` shows the existing worktrees. If there are none either, propose `~/workspace/worktree/<project>/<name>` and get confirmation.
   - `<name>` is the branch name with `/` replaced by `-` and `#` removed (`#123` → `123`), because Java can read a `#` in a path as a URL delimiter.
   - Local branch exists: `git worktree add <path> <branch>`
   - Only on the remote: `git worktree add --track -b <branch> <path> origin/<branch>`
   - New branch: `git worktree add --no-track -b <branch> <path> origin/<base branch>`. Take the base branch from the project's rule; if there is none, use the default branch that `git symbolic-ref --short refs/remotes/origin/HEAD` points to.
4. If the original checkout has a `mise.local.toml`, copy it into the worktree.
5. Run `create --project P --name <name> --source <path> --from <reference WAS>`, then check `problems` with `show`.
6. Build or start only when asked to.

- `--from` copies the build command, artifact, `--set` entries, JDK and `bin/setenv.sh` (JVM options).
- Pass `--opts` only to add or change options. They are appended, so for the same `-D` key the new value wins.
- If the worktree of an already registered WAS was recreated, do not create a new WAS; reconnect it with `set target --source <path>`.
- If there is no WAS to copy from yet, first create a reference WAS by following `Registering a new project`.

## Storage and cautions

- Everything is stored under `~/was`; the environment variable `WAS_ROOT` changes that. It belongs to each person and is not shared with the team.
- Registry: `~/was/registry.json`. Logs: `~/was/logs/` (for Tomcat, the instance's `logs/catalina.out`). Instances: `~/was/tomcat/execute/`.
- `deploy` keeps only one previous deployment, in `<instance>/.previous/`. Look there for files that were created inside the deployment while it was running.
- `logs` masks passwords, keys and JDBC URLs as `***`, but only in known forms. Reading a log file directly shows them unmasked.
- Properties files and logs can contain secrets such as database credentials. Do not copy those values into your answer, and do not register passwords with `--env` or `--set`.
