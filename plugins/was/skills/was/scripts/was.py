#!/usr/bin/env python3
"""프로젝트별 WAS 등록·생성·빌드·배포·기동 관리. 표준 라이브러리만 쓴다.

데이터는 $WAS_ROOT(기본 ~/was)에 둔다: registry.json, logs/, tomcat/{base,execute}/
"""
import sys

if not sys.platform.startswith("linux"):  # fcntl은 Windows에, /proc은 Windows·macOS에 없다
    sys.exit("오류: was는 Linux(WSL 포함)에서만 동작합니다. Windows에서는 WSL 안에서 Claude Code를 실행해 쓰세요.")

import argparse
import contextlib
import datetime
import filecmp
import fcntl
import glob
import hashlib
import json
import os
import re
import shlex
import shutil
import signal
import subprocess
import tarfile
import tempfile
import time
import zipfile

ROOT = os.path.abspath(os.path.expanduser(os.environ.get("WAS_ROOT", "~/was")))
REGISTRY = os.path.join(ROOT, "registry.json")
LOGS = os.path.join(ROOT, "logs")
EXECUTE = os.path.join(ROOT, "tomcat", "execute")
ARCHIVES = os.path.join(ROOT, "tomcat", "base", "apache-tomcat-*.tar.gz")


class WasError(Exception):
    pass


SECRET = re.compile(
    r"""((?:\bauth\.(?:k|iv)|passw(?:or)?d|\bpwd|secret|authorization|(?:access|refresh|auth)[-_]?token"""
    r"""|(?:api|private|access|encrypt(?:ion)?)[-_]?key)[\w.-]{0,30}["']?[ \t]*[:=][ \t]*)"""
    r"""("[^"\n]*"|'[^'\n]*'|(?:bearer|basic)[ \t]+\S+|[^\s,;&]+)""", re.I)


def mask(text):
    """로그에 섞인 비밀 값을 가린다. 알려진 형태만 잡으므로 완전하지는 않다."""
    text = SECRET.sub(r"\1***", text)
    text = re.sub(r"jdbc:[^\s\"'\]]+", "jdbc:***", text)
    return re.sub(r"(://[^\s/:@]+:)[^\s/@]+@", r"\1***@", text)


def path(p):
    return os.path.abspath(os.path.expanduser(p)) if p else p


# ---------------------------------------------------------------- registry

@contextlib.contextmanager
def flock(name, wait=True):
    os.makedirs(os.path.join(ROOT, ".lock"), exist_ok=True)
    with open(os.path.join(ROOT, ".lock", name), "w") as f:
        try:
            fcntl.flock(f, fcntl.LOCK_EX | (0 if wait else fcntl.LOCK_NB))
        except BlockingIOError:
            raise WasError(f"다른 세션이 {name} 작업 중입니다. 끝난 뒤 다시 실행하세요.")
        yield


def entry_lock(wid):
    return flock(wid.replace("/", "-"), wait=False)


def load():
    try:
        with open(REGISTRY, encoding="utf-8") as f:
            return json.load(f)
    except FileNotFoundError:
        return {}


@contextlib.contextmanager
def registry():
    """읽고-고치고-쓰기를 잠금 안에서 한다. 여러 세션이 동시에 등록해도 유실되지 않게."""
    with flock("registry"):
        data = load()
        yield data
        os.makedirs(ROOT, exist_ok=True)
        fd, tmp = tempfile.mkstemp(dir=ROOT, prefix=".registry-")
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False, indent=2)
        os.replace(tmp, REGISTRY)


def update(wid, **fields):
    with registry() as data:
        data[wid].update(fields)


def git(d, *args):
    if not d or not os.path.isdir(d):
        return None
    r = subprocess.run(["git", "-C", d, *args], capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else None


def source_state(src):
    status = git(src, "status", "--porcelain")
    return {"branch": git(src, "branch", "--show-current"),
            "commit": git(src, "rev-parse", "--short", "HEAD"), "dirty": bool(status)}


def artifact_path(e):
    p = expand(e["artifact"], e)
    return p if os.path.isabs(p) else os.path.join(e.get("source") or "", p)


def resolve(selector):
    """'프로젝트/이름', 유일한 '이름'·'프로젝트', 생략 시 현재 디렉터리의 소스로 찾는다."""
    data = load()
    if not data:
        raise WasError("등록된 WAS가 없습니다. scan / add / create 로 먼저 등록하세요.")
    if selector:
        if selector in data:
            return selector, data[selector]
        hits = ([k for k, e in data.items() if selector in (e["name"], e["project"])]
                or [k for k in data if selector.lower() in k.lower()])
    else:
        here = os.path.realpath(git(os.getcwd(), "rev-parse", "--show-toplevel") or os.getcwd())
        hits = [k for k, e in data.items()
                if e.get("source") and os.path.realpath(e["source"]) == here]
    if len(hits) == 1:
        return hits[0], data[hits[0]]
    what = f"'{selector}'" if selector else f"현재 디렉터리({os.getcwd()})"
    raise WasError(f"{what}에 해당하는 WAS가 {'여러 개 있' if hits else '없'}습니다. "
                   f"대상을 지정하세요: {', '.join(hits or sorted(data))}")


# ---------------------------------------------------------------- tomcat config

def read(p):
    # latin-1은 바이트를 그대로 보존하므로 인코딩을 몰라도 파일이 깨지지 않는다.
    with open(p, encoding="latin-1", newline="") as f:
        return f.read()


def write(p, text):
    with open(p, "w", encoding="latin-1", newline="") as f:
        f.write(text)


def server_ports(base):
    """server.xml의 주석 밖 (shutdown 포트, HTTP 포트)."""
    try:
        xml = re.sub(r"<!--.*?-->", "", read(os.path.join(base, "conf", "server.xml")), flags=re.S)
    except FileNotFoundError:
        return None, None
    shut = re.search(r'<Server\s[^>]*?\bport="(\d+)"', xml)
    http = None
    for tag in re.findall(r"<Connector\b[^>]*>", xml, flags=re.S):
        port = re.search(r'\bport="(\d+)"', tag)
        if port and "AJP" not in tag and 'SSLEnabled="true"' not in tag:
            http = int(port.group(1))
            break
    return (int(shut.group(1)) if shut else None), http


def set_server_ports(base, shutdown, http):
    p = os.path.join(base, "conf", "server.xml")
    text = read(p)
    masked = re.sub(r"<!--.*?-->", lambda m: " " * len(m.group()), text, flags=re.S)
    spans = []
    for pattern, value in ((r'<Server\s[^>]*?\bport="(\d+)"', shutdown),
                           (r'<Connector\s[^>]*?\bport="(\d+)"[^>]*?protocol="HTTP', http)):
        m = re.search(pattern, masked)
        if not m:
            raise WasError(f"{p}에서 포트 설정을 찾지 못했습니다.")
        spans.append((m.start(1), m.end(1), str(value)))
    for start, end, value in sorted(spans, reverse=True):
        text = text[:start] + value + text[end:]
    write(p, text)


def setenv_java(base):
    try:
        text = read(os.path.join(base, "bin", "setenv.sh"))
    except FileNotFoundError:
        return None
    found = re.findall(r"^\s*(?:export\s+)?JAVA_HOME=([\"']?)(.*?)\1\s*$", text, flags=re.M)
    return os.path.expandvars(os.path.expanduser(found[-1][1])) if found else None


def set_setenv_java(base, java_home):
    p = os.path.join(base, "bin", "setenv.sh")
    text = read(p) if os.path.exists(p) else "#!/bin/sh\n"
    line = f"export JAVA_HOME={shlex.quote(java_home)}"
    text, n = re.subn(r"^\s*(?:export\s+)?JAVA_HOME=.*$", lambda m: line, text, flags=re.M)
    if not n:
        text = text.rstrip("\n") + "\n" + line + "\n"
    write(p, text)


def copy_setenv(src_base, dest, base, java_home, opts):
    """원본 setenv.sh를 옮긴다. 원본 인스턴스 경로는 새 경로로 바꾸고 opts는 뒤에 더한다(같은 -D는 뒤가 이긴다)."""
    text = read(os.path.join(src_base, "bin", "setenv.sh"))
    text = re.sub(re.escape(src_base) + r"(?![\w.#-])", lambda m: base, text)
    if opts:
        text = text.rstrip("\n") + f'\nCATALINA_OPTS="$CATALINA_OPTS {opts}"\n'
    write(os.path.join(dest, "bin", "setenv.sh"), text)
    set_setenv_java(dest, java_home)
    if re.search(r"^[^#\n]*(jdwp|jmxremote\.port)", text, flags=re.M):
        print("주의: 복사한 setenv.sh에 디버그·JMX 포트가 있습니다. 원본과 겹치지 않게 바꾸세요.")


def java_home_of(e):
    if e["type"] == "tomcat":
        return setenv_java(e["base"]) or e.get("java_home") or os.environ.get("JAVA_HOME")
    return e.get("java_home")


def jdk_candidates():
    found = {}
    for pattern in ("~/.local/share/mise/installs/java/*", "~/.sdkman/candidates/java/*",
                    "/usr/lib/jvm/*"):
        for d in glob.glob(os.path.expanduser(pattern)):
            if os.path.basename(d) not in ("global", "latest", "current") \
                    and os.access(os.path.join(d, "bin", "java"), os.X_OK):
                real = os.path.realpath(d)
                # 같은 JDK의 별칭 중에서는 패치 업데이트에도 유지되는 짧은 이름을 고른다.
                if real not in found or len(d) < len(found[real]):
                    found[real] = d
    return sorted(found.values())


def check_java(java_home, wid):
    if not java_home or not os.access(os.path.join(java_home, "bin", "java"), os.X_OK):
        options = "\n  ".join(jdk_candidates()) or "(찾지 못함)"
        raise WasError(f"JDK가 없습니다: {java_home}\n설치된 JDK:\n  {options}\n"
                       f"바꾸려면: set {wid} --java-home <경로>")


# ---------------------------------------------------------------- processes

def listening_ports():
    ports = set()
    for p in ("/proc/net/tcp", "/proc/net/tcp6"):
        try:
            with open(p) as f:
                next(f)
                for line in f:
                    cols = line.split()
                    if cols[3] == "0A":
                        ports.add(int(cols[1].rsplit(":", 1)[1], 16))
        except FileNotFoundError:
            pass
    return ports


def stat_fields(pid):
    with open(f"/proc/{pid}/stat") as f:
        return f.read().rsplit(")", 1)[1].split()  # [0]=state [2]=pgrp [19]=starttime


def pids(e):
    """지금 살아 있는 이 WAS의 프로세스. 저장된 상태가 아니라 /proc을 보고 판단한다."""
    found = []
    if e["type"] == "tomcat":
        base = os.path.realpath(e["base"])
        for d in glob.glob("/proc/[0-9]*"):
            try:
                with open(d + "/cmdline", "rb") as f:
                    args = f.read().decode("utf-8", "replace").split("\0")
            except OSError:
                continue
            for a in args:
                if a.startswith("-Dcatalina.base=") and os.path.realpath(a.split("=", 1)[1]) == base:
                    found.append(int(d[6:]))
        return found
    run = e.get("run")
    if not run:
        return []
    try:
        if stat_fields(run["pid"])[19] != run["start"]:
            return []  # PID가 다른 프로세스에 재사용됨
    except OSError:
        pass  # 리더는 끝났어도 같은 그룹의 자식은 남을 수 있다
    for d in glob.glob("/proc/[0-9]*"):
        try:
            s = stat_fields(int(d[6:]))
        except OSError:
            continue
        if int(s[2]) == run["pid"] and s[0] != "Z":
            found.append(int(d[6:]))
    return found


def actual_ports(e):
    """이 WAS의 프로세스가 실제로 열어 둔 포트. 등록된 포트와 비교할 때 쓴다."""
    inodes = {}
    for p in ("/proc/net/tcp", "/proc/net/tcp6"):
        with contextlib.suppress(FileNotFoundError), open(p) as f:
            next(f)
            for line in f:
                cols = line.split()
                if cols[3] == "0A":
                    inodes[f"socket:[{cols[9]}]"] = int(cols[1].rsplit(":", 1)[1], 16)
    found = set()
    for pid in pids(e):
        for fd in glob.glob(f"/proc/{pid}/fd/*"):
            with contextlib.suppress(OSError):
                found.add(inodes.get(os.readlink(fd)))
    return sorted(found - {None})


def running_version(e):
    """cmd 유형이 지금 기동하면 돌게 될 코드: 빌드가 있으면 빌드 시점, 없으면 현재 소스."""
    now = source_state(e.get("source") or e["cwd"])
    if not now["commit"]:
        return None  # git 저장소가 아님
    if not e.get("build"):
        return now
    built = e.get("built") or {"branch": None, "commit": None, "dirty": False}
    if built["commit"] and built["commit"] != now["commit"]:
        print(f"주의: 빌드({built['branch']}@{built['commit']}) 뒤에 소스가 {now['branch']}@{now['commit']}(으)로 "
              "바뀌었습니다. 반영하려면 up 을 실행하세요.")
    return built


def ports_of(e):
    if e["type"] == "tomcat":
        return server_ports(e["base"])
    return None, e.get("port")


def reserved_ports():
    used = listening_ports()
    bases = [e["base"] for e in load().values() if e["type"] == "tomcat"]
    for base in set(bases + glob.glob(os.path.join(EXECUTE, "*"))):
        used.update(p for p in server_ports(base) if p)
    used.update(e["port"] for e in load().values() if e.get("port"))
    return used


def tail(p, n):
    try:
        with open(p, "rb") as f:
            f.seek(max(0, os.path.getsize(p) - 200_000))
            return mask("\n".join(f.read().decode("utf-8", "replace").splitlines()[-n:]))
    except FileNotFoundError:
        return f"(로그 없음: {p})"


def log_path(wid, e, build=False):
    if build:
        return os.path.join(LOGS, wid.replace("/", "-") + ".build.log")
    if e["type"] == "tomcat":
        return os.path.join(e["base"], "logs", "catalina.out")
    return os.path.join(LOGS, wid.replace("/", "-") + ".log")


def mise_env(cwd, env):
    """cwd에 적용되는 mise 설정(도구 경로와 [env])을 env에 반영한다. mise가 없으면 그대로 둔다."""
    mise = shutil.which("mise") or os.path.expanduser("~/.local/bin/mise")
    if not os.path.exists(mise):
        return env

    def run(*args):
        r = subprocess.run([mise, *args], capture_output=True, text=True, cwd=cwd, env=env)
        try:
            if r.returncode == 0:
                return json.loads(r.stdout)
        except ValueError:
            pass
        raise WasError(f"mise 설정을 읽지 못했습니다 ({cwd}). 받은 프로젝트라면 설정 내용을 확인한 뒤 "
                       f"mise trust 를 실행하세요.\n{mask(r.stderr.strip())}")

    # 프로젝트가 지정한 버전이 없으면 다른 버전으로 조용히 실행되므로 막는다. 전역 도구는 무관할 수 있어 제외.
    global_dir = os.path.expanduser("~/.config/mise") + os.sep
    missing = [f"{tool}@{v.get('requested_version') or v.get('version')}"
               for tool, versions in run("ls", "--current", "--missing", "--json").items()
               for v in versions if not (v.get("source") or {}).get("path", "").startswith(global_dir)]
    if missing:
        raise WasError(f"프로젝트가 지정한 도구가 설치돼 있지 않습니다: {', '.join(missing)}\n"
                       f"설치: cd {cwd} && mise install")
    return {**env, **{k: v for k, v in run("env", "--json").items() if v is not None}}


def base_env(java_home, cwd=None):
    env = {k: v for k, v in os.environ.items() if not k.startswith(("CATALINA_", "__MISE_"))}
    env = mise_env(cwd or os.path.expanduser("~"), env)
    if java_home:  # 등록된 JDK(Tomcat은 setenv.sh)가 mise보다 우선한다
        env["JAVA_HOME"] = java_home
        env.pop("JRE_HOME", None)
        env["PATH"] = os.path.join(java_home, "bin") + os.pathsep + env.get("PATH", "")
    return env


def app_dir(e):
    return os.path.join(e["base"], "webapps", e.get("context", "ROOT")) if e["type"] == "tomcat" else ""


def expand(text, e):
    for key, value in (("{base}", e.get("base", "")), ("{app}", app_dir(e)),
                       ("{source}", e.get("source") or ""), ("{home}", os.path.expanduser("~"))):
        text = text.replace(key, value)
    return text


def app_logs(e):
    return sorted(glob.glob(os.path.join(e["base"], "logs", "localhost.[0-9]*.log")))


def failure_cause(e, offsets):
    """이번 기동에서 localhost 로그에 추가된 예외의 첫 줄과 가장 안쪽 원인."""
    text = ""
    for p in app_logs(e):
        with open(p, "rb") as f:
            f.seek(offsets.get(p, 0))
            text += f.read().decode("utf-8", "replace")
    lines = [l.strip() for l in text.splitlines()]
    first = [l for l in lines if re.match(r"[\w.$]+(Exception|Error)\b", l)][:1]
    causes = [l for l in lines if l.startswith("Caused by:")][-1:]
    return [mask(l)[:500] for l in first + causes]


def app_failed(e):
    """지금 떠 있는 바로 그 프로세스가 앱 기동에 실패한 것인지."""
    f = e.get("failed")
    try:
        return bool(f) and f["pid"] in pids(e) and stat_fields(f["pid"])[19] == f["start"]
    except OSError:
        return False


def start(wid, e, timeout):
    if app_failed(e):
        raise WasError(f"{wid}: Tomcat은 떠 있지만 애플리케이션 기동에 실패한 상태입니다. "
                       f"원인을 해결한 뒤 restart 하세요.\n" + "\n".join(e["failed"]["cause"]))
    if pids(e):
        print(f"{wid}: 이미 실행 중 (pid {', '.join(map(str, pids(e)))})")
        return 0
    shut, http = ports_of(e)
    busy = [p for p in (shut, http) if p and p in listening_ports()]
    if busy:
        owner = [k for k, o in load().items() if k != wid and pids(o) and set(busy) & set(ports_of(o))]
        raise WasError(f"{wid}: 포트 {busy} 이미 사용 중" +
                       (f" ({', '.join(owner)})" if owner else " (등록되지 않은 프로세스)"))
    java_home = java_home_of(e)
    if e["type"] == "tomcat" or java_home:
        check_java(java_home, wid)
    log = log_path(wid, e)
    os.makedirs(os.path.dirname(log), exist_ok=True)
    offset = os.path.getsize(log) if os.path.exists(log) else 0
    env = base_env(java_home, e.get("cwd"))  # tomcat은 cwd가 없어 전역 설정을 쓴다
    app_offsets = {p: os.path.getsize(p) for p in app_logs(e)} if e["type"] == "tomcat" else {}

    proc = None
    if e["type"] == "tomcat":
        base = e["base"]
        script = os.path.join(base, "bin", "catalina.sh")
        if not os.path.exists(script):
            raise WasError(f"Tomcat이 아닙니다: {base}")
        env.update(CATALINA_HOME=base, CATALINA_BASE=base)
        with contextlib.suppress(FileNotFoundError):
            os.remove(os.path.join(base, "temp", "tomcat.pid"))  # 실행 중이 아니므로 남은 파일
        r = subprocess.run([script, "start"], env=env, cwd=base, start_new_session=True,
                           stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                           stderr=subprocess.PIPE, text=True)
        if r.returncode:
            raise WasError(f"{wid}: 기동 실패\n{mask(r.stderr)}")
    else:
        env.update({k: expand(v, e) for k, v in e.get("env", {}).items()})
        with open(log, "ab") as out:
            proc = subprocess.Popen(["bash", "-c", expand(e["cmd"], e)], cwd=e["cwd"], env=env,
                                    stdin=subprocess.DEVNULL, stdout=out, stderr=out,
                                    start_new_session=True)
        e["run"] = {"pid": proc.pid, "start": stat_fields(proc.pid)[19]}
        version = running_version(e)
        if version:
            version = {k: version.get(k) for k in ("branch", "commit", "dirty")}
            version["at"] = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
        update(wid, run=e["run"], deployed=version)

    began = time.time()
    mismatch = None  # 다른 포트만 열린 채로 지난 시간
    while time.time() - began < timeout:
        time.sleep(1)
        if proc:
            proc.poll()
        with open(log, "rb") as f:
            f.seek(offset if os.path.getsize(log) >= offset else 0)
            new = f.read().decode("utf-8", "replace")
        alive = pids(e)
        if not alive and time.time() - began > 3:
            raise WasError(f"{wid}: 프로세스가 종료됨. 로그 끝부분:\n{tail(log, 40)}")
        if e["type"] == "tomcat":
            lines = new.splitlines()
            bad = [l for l in lines if ("SEVERE" in l or "심각" in l)
                   and ("startup failed" in l or "StandardContext.startInternal" in l
                        or "HostConfig.deploy" in l)]
            done = any("Catalina.start " in l and "SEVERE" not in l and "심각" not in l for l in lines)
            if done and bad:
                cause = failure_cause(e, app_offsets) or [mask(l) for l in bad[:5]]
                if alive:
                    update(wid, failed={"pid": alive[0], "start": stat_fields(alive[0])[19], "cause": cause})
                raise WasError(f"{wid}: Tomcat은 떴지만 애플리케이션 기동 실패 (프로세스는 실행 중)\n"
                               + "\n".join(cause) + f"\n상세: logs {wid} --app")
        else:
            done = bool(alive) and (http in listening_ports() if http else time.time() - began > 5)
            actual = [] if done and http else actual_ports(e)
            if done and len(actual) == 1:
                http = actual[0]
            if not done and http and actual:
                mismatch = mismatch or time.time()
                # 보조 포트를 먼저 여는 서버도 있어 잠시 더 기다린다
                if time.time() - mismatch > 10:
                    print(f"{wid}: 등록된 포트 {http}이(가) 아니라 {', '.join(map(str, actual))}에서 실행 중입니다.\n"
                          f"등록을 맞추려면: set {wid} --port {actual[0]}\n"
                          f"서버를 맞추려면: 실행 명령(--cmd)이나 환경변수(--env PORT={http})를 바꾼 뒤 restart")
                    return 2
        if done:
            url = f" → http://localhost:{http}/" if http else ""
            if e["type"] == "tomcat" and e.get("context", "ROOT") != "ROOT":
                url += e["context"] + "/"
            print(f"{wid}: 기동 완료 ({int(time.time() - began)}초){url}")
            return 0
    print(f"{wid}: {timeout}초 안에 기동 확인 못 함 (프로세스는 실행 중). 로그: {log}\n{tail(log, 20)}")
    return 2


def stop(wid, e):
    alive = pids(e)
    if not alive:
        print(f"{wid}: 실행 중이 아님")
    else:
        for sig, wait in ((signal.SIGTERM, 30), (signal.SIGKILL, 5)):
            for pid in pids(e):
                with contextlib.suppress(ProcessLookupError):
                    os.kill(pid, sig)
            until = time.time() + wait
            while pids(e) and time.time() < until:
                time.sleep(0.5)
            if not pids(e):
                break
        if pids(e):
            raise WasError(f"{wid}: 중지하지 못함 (pid {pids(e)})")
        print(f"{wid}: 중지")
    if e["type"] == "tomcat":
        with contextlib.suppress(FileNotFoundError):
            os.remove(os.path.join(e["base"], "temp", "tomcat.pid"))
    else:
        update(wid, run=None)
        e["run"] = None


def build(wid, e):
    if not e.get("build"):
        raise WasError(f"{wid}: 빌드 명령이 없습니다. set {wid} --build '<명령>'")
    cwd = e.get("source") or e.get("cwd")
    if not cwd or not os.path.isdir(cwd):
        raise WasError(f"{wid}: 소스 디렉터리가 없습니다: {cwd}")
    java_home = java_home_of(e)
    if java_home:
        check_java(java_home, wid)
    log = log_path(wid, e, build=True)
    os.makedirs(LOGS, exist_ok=True)
    command = expand(e["build"], e)
    state = source_state(cwd)  # 빌드 중 브랜치를 바꿔도 시작 시점 기준으로 남긴다
    env = base_env(java_home, cwd)
    print(f"{wid}: 빌드 중 [{git(cwd, 'branch', '--show-current') or '-'}] {command}\n로그: {log}", flush=True)
    with open(log, "wb") as out:
        code = subprocess.run(["bash", "-c", command], cwd=cwd, env=env,
                              stdin=subprocess.DEVNULL, stdout=out, stderr=out).returncode
    if code:
        raise WasError(f"{wid}: 빌드 실패 (exit {code})\n{tail(log, 60)}")
    if e.get("artifact") and os.path.exists(artifact_path(e)):
        state["mtime"] = os.path.getmtime(artifact_path(e))
    e["built"] = state
    update(wid, built=state)
    print(f"{wid}: 빌드 성공" + (" (커밋하지 않은 변경 포함)" if state["dirty"] else ""))


def apply_patches(root, e):
    """배포본의 properties 값만 바꾼다. 소스 파일은 건드리지 않고, 값은 출력하지 않는다."""
    for p in e.get("patches", []):
        target = os.path.join(root, p["file"])
        if not os.path.isfile(target):
            raise WasError(f"치환할 파일이 배포본에 없습니다: {p['file']}")
        value = expand(p["value"], e).encode("utf-8").decode("latin-1")
        pattern = r"^([ \t]*" + re.escape(p["key"]) + r"[ \t]*[=:][ \t]*)[^\r\n]*"
        text, n = re.subn(pattern, lambda m: m.group(1) + value, read(target), flags=re.M)
        if not n:
            raise WasError(f"{p['file']}에 키가 없습니다: {p['key']}")
        write(target, text)


def deploy(wid, e, timeout, restart=True):
    if e["type"] != "tomcat":
        raise WasError(f"{wid}: deploy는 tomcat 유형만 해당합니다. build 후 restart 하세요.")
    if not e.get("artifact"):
        raise WasError(f"{wid}: 배포 대상이 없습니다. set {wid} --artifact <war 경로>")
    artifact = artifact_path(e)
    if not os.path.exists(artifact):
        raise WasError(f"{wid}: 빌드 산출물이 없습니다: {artifact}")

    target = app_dir(e)
    staging = tempfile.mkdtemp(dir=e["base"], prefix=".deploy-")
    try:
        new = os.path.join(staging, "app")
        if os.path.isdir(artifact):
            shutil.copytree(artifact, new)
        else:
            with zipfile.ZipFile(artifact) as z:
                z.extractall(new)
        apply_patches(new, e)  # 교체 전에 해야 실패해도 기존 배포본이 남는다
        was_running = bool(pids(e))
        if was_running:
            stop(wid, e)
        backup = os.path.join(e["base"], ".previous", os.path.basename(target))
        if os.path.exists(target):
            shutil.rmtree(backup, ignore_errors=True)
            os.makedirs(os.path.dirname(backup), exist_ok=True)
            os.rename(target, backup)
        os.rename(new, target)
        shutil.rmtree(os.path.join(e["base"], "work", "Catalina", "localhost",
                                   os.path.basename(target)), ignore_errors=True)
    finally:
        shutil.rmtree(staging, ignore_errors=True)

    # 이 스크립트가 빌드한 산출물일 때만 커밋을 안다. 지금 브랜치로 추측하지 않는다.
    built = e.get("built") or {}
    if built.get("mtime") != os.path.getmtime(artifact):
        built = {}
    info = {
        "at": datetime.datetime.now().strftime("%Y-%m-%d %H:%M"),
        "branch": built.get("branch"),
        "commit": built.get("commit"),
        "dirty": built.get("dirty", False),
        "artifact_time": datetime.datetime.fromtimestamp(os.path.getmtime(artifact)).strftime("%Y-%m-%d %H:%M"),
    }
    update(wid, deployed=info)
    print(f"{wid}: 배포 완료 → {target} (산출물 {info['artifact_time']}, 치환 {len(e.get('patches', []))}건)"
          + ("" if built else "\n주의: was로 빌드한 산출물이 아니어서 커밋을 알 수 없습니다."))
    if was_running and restart:
        return start(wid, e, timeout)
    return 0


# 컴파일이나 배포 때 치환이 필요 없는 정적 파일만 옮긴다. xml·properties를 덮으면 치환한 값이 사라진다.
SYNC_EXT = {".jsp", ".jspf", ".tag", ".tagf", ".js", ".mjs", ".css", ".map", ".html", ".htm", ".json",
            ".png", ".jpg", ".jpeg", ".gif", ".svg", ".ico", ".webp", ".woff", ".woff2", ".ttf", ".eot"}


def sync(wid, e, dry_run=False):
    if e["type"] != "tomcat":
        raise WasError(f"{wid}: sync는 tomcat 유형만 해당합니다. 개발 서버의 자동 반영을 쓰거나 up 하세요.")
    src = e.get("source")
    webroot = os.path.join(src or "", e.get("webroot", "src/main/webapp"))
    if not src or not os.path.isdir(webroot):
        raise WasError(f"{wid}: 웹 소스 폴더가 없습니다: {webroot} (set {wid} --source / --webroot)")
    target = app_dir(e)
    if not os.path.isdir(os.path.join(target, "WEB-INF")) or not e.get("deployed"):
        raise WasError(f"{wid}: was로 배포한 적이 없습니다. 먼저 up 하세요.")

    changed = []
    for d, dirs, files in os.walk(webroot):
        rel_dir = os.path.relpath(d, webroot)
        if rel_dir == "WEB-INF":  # 빌드가 만드는 영역
            dirs[:] = [x for x in dirs if x not in ("classes", "lib")]
        for f in files:
            rel = os.path.normpath(os.path.join(rel_dir, f))
            source, dest = os.path.join(d, f), os.path.join(target, rel)
            if os.path.splitext(f)[1].lower() not in SYNC_EXT or os.path.islink(source):
                continue
            if not os.path.isfile(dest) or not filecmp.cmp(source, dest, shallow=False):
                changed.append((rel, source, dest))

    built = e["deployed"].get("commit")
    if built:  # 복사만으로는 반영되지 않는 변경을 알려 준다
        diff = git(src, "diff", "--name-only", built, "--", "src/main/java", "src/main/resources") or ""
        new = git(src, "ls-files", "--others", "--exclude-standard", "--", "src/main/java", "src/main/resources") or ""
        rest = sorted(set((diff + "\n" + new).split()))
        if rest:
            print(f"주의: 배포한 빌드 이후 바뀐 Java·리소스 {len(rest)}개는 sync 대상이 아닙니다. 반영하려면 up 하세요.")

    for rel, source, dest in sorted(changed):
        if not dry_run:
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            shutil.copyfile(source, dest)  # 수정 시각이 새로 찍혀야 JSP가 다시 컴파일된다
    for rel, _, _ in sorted(changed)[:20]:
        print(f"  {rel}")
    if len(changed) > 20:
        print(f"  … 외 {len(changed) - 20}개")
    if not changed:
        print(f"{wid}: 바뀐 파일이 없습니다.")
    elif dry_run:
        print(f"{wid}: {len(changed)}개가 다릅니다. 복사하지 않았습니다.")
    else:
        update(wid, deployed={**e["deployed"], "synced": True})
        print(f"{wid}: {len(changed)}개 복사. 몇 초 뒤 새로고침하세요.")


# ---------------------------------------------------------------- commands

def parse_patch(spec):
    m = re.match(r"^([^:]+):([^=]+)=(.*)$", spec)
    if not m:
        raise WasError(f"--set 형식은 '배포본상대경로:키=값' 입니다: {spec}")
    file, key, value = (s.strip() for s in m.groups())
    if os.path.isabs(file) or ".." in file.split("/"):
        raise WasError(f"치환 파일은 배포본 안의 상대경로여야 합니다: {file}")
    return {"file": file, "key": key, "value": value}


def apply_options(e, a):
    """add/create/set 이 공유하는 옵션을 항목에 반영한다."""
    for field in ("source", "base", "cwd", "java_home"):
        if getattr(a, field, None):
            e[field] = path(getattr(a, field))
    for field in ("build", "artifact", "context", "cmd", "port", "webroot"):
        if getattr(a, field, None):
            e[field] = getattr(a, field)
    if getattr(a, "env", None):
        if any(not re.match(r"[A-Za-z_]\w*=", x) for x in a.env):
            raise WasError("--env 형식은 '이름=값' 입니다. 예: --env NODE_ENV=development")
        env = e.setdefault("env", {})
        env.update(dict(x.split("=", 1) for x in a.env))
    for spec in getattr(a, "set_", None) or []:
        p = parse_patch(spec)
        e["patches"] = [q for q in e.get("patches", [])
                        if (q["file"], q["key"]) != (p["file"], p["key"])] + [p]
    context = e.get("context", "ROOT")
    if not re.match(r"^[\w][\w.#-]*$", context):
        raise WasError(f"context 이름이 올바르지 않습니다: {context}")


def new_entry(project, name, kind):
    for part in (project, name):
        if not re.match(r"^[\w#][\w.#-]*$", part):
            raise WasError(f"프로젝트·이름에는 문자, 숫자, . _ - # 만 쓸 수 있습니다: {part}")
    return f"{project}/{name}", {"project": project, "name": name, "type": kind}


def cmd_add(a):
    wid, e = new_entry(a.project, a.name.replace("/", "-"), a.kind)
    apply_options(e, a)
    if a.kind == "tomcat":
        if not e.get("base") or not os.path.exists(os.path.join(e["base"], "bin", "catalina.sh")):
            raise WasError("--base 에 Tomcat 인스턴스 디렉터리를 지정하세요.")
        if a.java_home:
            set_setenv_java(e["base"], e["java_home"])
    else:
        if not e.get("cmd"):
            raise WasError("--cmd 가 필요합니다.")
        e.setdefault("cwd", e.get("source") or os.getcwd())
    with registry() as data:
        if wid in data:
            raise WasError(f"이미 등록됨: {wid} (바꾸려면 set)")
        dup = [k for k, o in data.items()
               if e.get("base") and o.get("base") and os.path.realpath(o["base"]) == os.path.realpath(e["base"])]
        if dup:
            raise WasError(f"같은 디렉터리가 이미 등록됨: {dup[0]}")
        data[wid] = e
    print(f"{wid}: 등록")


def cmd_create(a):
    wid, e = new_entry(a.project, a.name.replace("/", "-"), "tomcat")
    if wid in load():
        raise WasError(f"이미 등록됨: {wid}")
    src = None
    if a.from_:
        _, src = resolve(a.from_)
        if src["type"] != "tomcat":
            raise WasError("--from 은 tomcat 항목이어야 합니다.")
        for field in ("build", "artifact", "context", "patches", "webroot"):
            if field in src:
                e[field] = src[field]
        e["java_home"] = java_home_of(src)
    apply_options(e, a)
    java_home = e.get("java_home") or os.environ.get("JAVA_HOME")
    check_java(java_home, wid)
    e["java_home"] = java_home

    with flock("create"):
        base = os.path.join(EXECUTE, e["name"])
        if os.path.exists(base):
            base = os.path.join(EXECUTE, f"{e['project']}-{e['name']}")
        if os.path.exists(base):
            raise WasError(f"디렉터리가 이미 있습니다: {base} (add 로 등록하세요)")
        archive = path(a.archive) if a.archive else max(
            glob.glob(ARCHIVES), default=None,
            key=lambda p: [int(n) for n in re.findall(r"\d+", os.path.basename(p))])
        if not archive or not os.path.exists(archive):
            raise WasError(f"Tomcat 압축 파일이 없습니다: {path(a.archive) if a.archive else ARCHIVES}\n"
                           "프로젝트에 맞는 버전의 apache-tomcat-<버전>.tar.gz를 이 위치에 두거나 --archive 로 지정하세요.")
        if os.path.exists(archive + ".sha512"):
            digest = hashlib.sha512()
            with open(archive, "rb") as f:
                for chunk in iter(lambda: f.read(1 << 20), b""):
                    digest.update(chunk)
            if digest.hexdigest() != read(archive + ".sha512").split()[0].lower():
                raise WasError(f"압축 파일의 sha512가 다릅니다: {archive}")

        used = reserved_ports()
        for p in (a.port, a.shutdown_port):
            if p and p in used:
                raise WasError(f"포트 {p}는 이미 쓰이고 있습니다.")
        http = a.port or next(p for p in range(8080, 9000) if p not in used)
        shut = a.shutdown_port or next(p for p in range(8005, 9000) if p not in used | {http, 8009, 8443})
        e.pop("port", None)  # tomcat 포트의 기준은 server.xml

        os.makedirs(EXECUTE, exist_ok=True)
        tmp = tempfile.mkdtemp(dir=EXECUTE, prefix=".create-")
        try:
            with tarfile.open(archive) as t:
                members = []
                for m in t.getmembers():
                    parts = m.name.split("/", 1)
                    if len(parts) == 2 and parts[1] and ".." not in m.name.split("/"):
                        m.name = parts[1]
                        members.append(m)
                safe = {"filter": "tar"} if hasattr(tarfile, "tar_filter") else {}
                t.extractall(tmp, members=members, **safe)
            set_server_ports(tmp, shut, http)
            if src and os.path.exists(os.path.join(src["base"], "bin", "setenv.sh")):
                copy_setenv(src["base"], tmp, base, java_home, a.opts)  # base: 옮긴 뒤의 최종 경로
            else:
                write(os.path.join(tmp, "bin", "setenv.sh"),
                      "#!/bin/sh\n"
                      f"export JAVA_HOME={shlex.quote(java_home)}\n"
                      'export CATALINA_PID="$CATALINA_BASE/temp/tomcat.pid"\n'
                      f'CATALINA_OPTS="$CATALINA_OPTS {a.opts or "-Dfile.encoding=UTF-8"}"\n')
            os.chmod(os.path.join(tmp, "bin", "setenv.sh"), 0o755)
            os.chmod(tmp, 0o755)
            os.rename(tmp, base)
        finally:
            shutil.rmtree(tmp, ignore_errors=True)
        e["base"] = base
        with registry() as data:
            data[wid] = e
    print(f"{wid}: 생성 → {base} (HTTP {http}, shutdown {shut})")


def cmd_set(a):
    wid, _ = resolve(a.target)
    # 두 잠금 안에서 최신 상태를 고친다. 도중에 오류가 나면 저장되지 않는다.
    with entry_lock(wid), registry() as data:
        e = data[wid]
        current = ports_of(e)
        apply_options(e, a)
        for spec in a.unset or []:
            file, _, key = spec.partition(":")
            e["patches"] = [p for p in e.get("patches", []) if (p["file"], p["key"]) != (file, key)]
        used = reserved_ports()
        own = set(current) | set(actual_ports(e) if e["type"] == "cmd" else [])  # 자기 포트는 충돌이 아니다
        for p in (a.port, a.shutdown_port):
            if p and p not in own and p in used:
                raise WasError(f"포트 {p}는 다른 WAS에 배정됐거나 사용 중입니다.")
        if e["type"] == "tomcat":
            e.pop("port", None)
            shut, http = a.shutdown_port or current[0], a.port or current[1]
            if shut == http:
                raise WasError(f"HTTP와 shutdown 포트가 같습니다: {http}")
            if a.port or a.shutdown_port:
                set_server_ports(e["base"], shut, http)
            if a.java_home:
                set_setenv_java(e["base"], e["java_home"])
        running = pids(e)
    print(f"{wid}: 수정" + (" (실행 중이라 재기동해야 반영)" if running else ""))


def cmd_list(a):
    data = {k: e for k, e in load().items() if not a.project or e["project"] == a.project}
    if not data:
        print("등록된 WAS가 없습니다.")
        return
    def port_text(e):
        port = ports_of(e)[1]
        actual = actual_ports(e) if e["type"] == "cmd" else []
        if actual and port not in actual:
            return f"{port or ''}→{','.join(map(str, actual))}"
        return str(port or "-")

    rows = [("ID", "유형", "상태", "포트", "소스 브랜치", "배포본")]
    for wid in sorted(data):
        e = data[wid]
        d = e.get("deployed")
        src = e.get("source") or e.get("cwd")
        base_missing = e["type"] == "tomcat" and not os.path.isdir(e["base"])
        rows.append((wid, e["type"],
                     "경로없음" if base_missing else "기동실패" if app_failed(e) else "실행중" if pids(e) else "중지",
                     port_text(e),
                     git(src, "branch", "--show-current") or ("소스없음" if src and not os.path.isdir(src) else "-"),
                     (f"{d['branch'] or '-'}@{d['commit']}{'+수정' if d.get('dirty') else ''}{'+sync' if d.get('synced') else ''}" if d["commit"]
                      else "커밋불명") + f" {d['at']}" if d else "-"))

    def width(s):
        return sum(2 if "\uac00" <= c <= "\ud7a3" else 1 for c in s)

    widths = [max(width(r[i]) for r in rows) for i in range(len(rows[0]))]
    for r in rows:
        print("  ".join(c + " " * (widths[i] - width(c)) for i, c in enumerate(r)).rstrip())


def cmd_show(a):
    wid, e = resolve(a.target)
    shut, http = ports_of(e)
    info = dict(e, id=wid, running_pids=pids(e), java_home=java_home_of(e),
                http_port=http, log=log_path(wid, e))
    if e["type"] == "tomcat":
        info["shutdown_port"] = shut
    info.pop("run", None)
    if e["type"] == "cmd":
        info["actual_ports"] = actual_ports(e)
    info["env"] = sorted(info.get("env", {}))  # 값에는 비밀이 있을 수 있다
    info["patches"] = [mask(f"{p['file']}:{p['key']}={p['value']}") for p in e.get("patches", [])]
    for field in ("cmd", "build"):
        if info.get(field):
            info[field] = mask(info[field])
    problems = ["애플리케이션 기동 실패 상태"] if app_failed(e) else []
    for label, p in (("source", e.get("source")), ("base", e.get("base")), ("cwd", e.get("cwd")),
                     ("JAVA_HOME", info["java_home"])):
        if p and not os.path.exists(p):
            problems.append(f"{label} 경로 없음: {p}")
    others = [k for k, o in load().items() if k != wid and set(ports_of(o)) & {shut, http} - {None}]
    if others:
        problems.append(f"포트가 겹치는 WAS: {', '.join(others)}")
    info["problems"] = problems
    print(json.dumps(info, ensure_ascii=False, indent=2))


def cmd_scan(a):
    known = {os.path.realpath(e["base"]) for e in load().values() if e.get("base")}
    found = [d for d in sorted(glob.glob(os.path.join(EXECUTE, "*")))
             if os.path.exists(os.path.join(d, "bin", "catalina.sh")) and os.path.realpath(d) not in known]
    if not found:
        print("등록되지 않은 Tomcat 인스턴스가 없습니다.")
    for d in found:
        shut, http = server_ports(d)
        java = setenv_java(d)
        missing = "" if not java or os.path.isdir(java) else " (없음)"
        print(f"{d}  HTTP {http}, shutdown {shut}, JAVA_HOME {java}{missing}")


def cmd_run(a):
    wid, _ = resolve(a.target)
    with entry_lock(wid):
        e = load()[wid]  # 잠금을 얻은 뒤의 최신 상태
        if a.command == "build":
            build(wid, e)
        elif a.command == "deploy":
            return deploy(wid, e, a.timeout)
        elif a.command == "sync":
            sync(wid, e, a.dry_run)
        elif a.command == "start":
            return start(wid, e, a.timeout)
        elif a.command == "stop":
            stop(wid, e)
        elif a.command == "restart":
            stop(wid, e)
            return start(wid, e, a.timeout)
        elif a.command == "up":  # 빌드가 실패하면 실행 중인 서버는 그대로 둔다
            if e.get("build"):
                build(wid, e)
            if e["type"] == "tomcat" and e.get("artifact"):
                deploy(wid, e, a.timeout, restart=False)
            if pids(e):
                stop(wid, e)
            return start(wid, e, a.timeout)


def cmd_logs(a):
    wid, e = resolve(a.target)
    log = log_path(wid, e, build=a.build_log)
    if a.app:
        if e["type"] != "tomcat" or not app_logs(e):
            raise WasError(f"{wid}: 애플리케이션 로그(localhost.날짜.log)가 없습니다.")
        log = app_logs(e)[-1]
    print(f"[{log}]\n{tail(log, a.lines)}")


def cmd_remove(a):
    wid, _ = resolve(a.target)
    with entry_lock(wid), registry() as data:
        e = data[wid]
        if pids(e):
            raise WasError(f"{wid}: 실행 중입니다. 먼저 stop 하세요.")
        del data[wid]
    print(f"{wid}: 등록 해제" + (f" (파일은 남아 있음: {e['base']})" if e.get("base") else ""))


def size_mb(p):
    r = subprocess.run(["du", "-sk", p], capture_output=True, text=True)
    return int(r.stdout.split()[0]) // 1024 if r.stdout else 0


def files_under(root):
    return {os.path.relpath(os.path.join(d, f), root) for d, _, fs in os.walk(root) for f in fs}


def cmd_clean(a):
    """이전 배포본과 중단된 배포의 임시 폴더만 다룬다. --yes 없이는 보여 주기만 한다."""
    if a.yes and not a.target:
        raise WasError("지우려면 대상을 지정하세요. 예: clean 프로젝트/이름 --yes")
    targets = [resolve(a.target)] if a.target else sorted(load().items())
    for wid, e in targets:
        if e["type"] != "tomcat" or not os.path.isdir(e["base"]):
            continue
        with entry_lock(wid):  # 배포 중인 임시 폴더를 지우지 않게
            previous = os.path.join(e["base"], ".previous")
            junk = [d for d in [previous] + glob.glob(os.path.join(e["base"], ".deploy-*")) if os.path.isdir(d)]
            print(f"{wid}: 전체 {size_mb(e['base'])}MB, 정리 가능 {sum(map(size_mb, junk))}MB")
            for d in junk:
                print(f"  {d}")
            if os.path.isdir(previous):
                only = files_under(previous) - files_under(os.path.join(e["base"], "webapps"))
                print(f"  이전 배포본에만 있는 파일 {len(only)}개" + "".join(f"\n    {f}" for f in sorted(only)[:10]))
            if a.yes:
                for d in junk:
                    shutil.rmtree(d)
                print("  삭제함" if junk else "  지울 것 없음")
    if not a.yes:
        print("삭제하지 않았습니다. 지우려면: clean <대상> --yes")


def main():
    ap = argparse.ArgumentParser(prog="was.py", description=__doc__.splitlines()[0])
    sub = ap.add_subparsers(dest="command", required=True)

    def options(p):
        p.add_argument("--source", help="소스(git worktree) 디렉터리")
        p.add_argument("--build", help="소스 디렉터리에서 실행할 빌드 명령")
        p.add_argument("--artifact", help="WAR 파일 또는 전개 디렉터리 (소스 기준 상대경로 가능)")
        p.add_argument("--context", help="webapps 아래 이름 (기본 ROOT)")
        p.add_argument("--java-home")
        p.add_argument("--webroot", help="sync할 웹 소스 (소스 기준 상대경로, 기본 src/main/webapp)")
        p.add_argument("--port", type=int, help="HTTP 포트")
        p.add_argument("--set", dest="set_", action="append", metavar="파일:키=값",
                       help="배포할 때 바꿀 properties 값. {app} {base} {source} {home} 사용 가능")

    p = sub.add_parser("list", help="목록과 상태")
    p.add_argument("--project")
    p.set_defaults(fn=cmd_list)
    sub.add_parser("scan", help="미등록 Tomcat 찾기").set_defaults(fn=cmd_scan)

    p = sub.add_parser("add", help="기존 WAS 등록")
    p.add_argument("kind", choices=["tomcat", "cmd"])
    p.add_argument("--project", required=True)
    p.add_argument("--name", required=True)
    p.add_argument("--base", help="tomcat: 인스턴스 디렉터리")
    p.add_argument("--cmd", help="cmd: 서버 기동 명령 (foreground로 도는 것)")
    p.add_argument("--cwd", help="cmd: 기동 디렉터리")
    p.add_argument("--env", action="append", metavar="K=V")
    options(p)
    p.set_defaults(fn=cmd_add)

    p = sub.add_parser("create", help="Tomcat 인스턴스를 만들고 등록")
    p.add_argument("--project", required=True)
    p.add_argument("--name", required=True, help="보통 브랜치명")
    p.add_argument("--from", dest="from_", help="빌드·배포 설정, JDK, setenv.sh(JVM 옵션)를 가져올 기존 WAS")
    p.add_argument("--opts", help="CATALINA_OPTS에 더할 JVM 옵션 (--from 이면 원본 setenv.sh에 덧붙임)")
    p.add_argument("--shutdown-port", type=int)
    p.add_argument("--archive")
    options(p)
    p.set_defaults(fn=cmd_create)

    p = sub.add_parser("set", help="등록 정보 수정")
    p.add_argument("target")
    p.add_argument("--cmd")
    p.add_argument("--cwd")
    p.add_argument("--env", action="append", metavar="K=V")
    p.add_argument("--shutdown-port", type=int)
    p.add_argument("--unset", action="append", metavar="파일:키", help="치환 항목 삭제")
    options(p)
    p.set_defaults(fn=cmd_set)

    for name, help_ in (("show", "상세와 점검"), ("remove", "등록 해제 (파일은 유지)")):
        p = sub.add_parser(name, help=help_)
        p.add_argument("target", nargs="?" if name == "show" else None)
        p.set_defaults(fn=cmd_show if name == "show" else cmd_remove)

    for name, help_ in (("build", "빌드"), ("deploy", "산출물 배포"), ("start", "기동"),
                        ("stop", "중지"), ("restart", "재기동"), ("up", "빌드→배포→재기동")):
        p = sub.add_parser(name, help=help_)
        p.add_argument("target", nargs="?")
        p.add_argument("--timeout", type=int, default=180, help="기동 확인 대기(초)")
        p.set_defaults(fn=cmd_run)

    p = sub.add_parser("clean", help="용량 확인, 이전 배포본 정리")
    p.add_argument("target", nargs="?")
    p.add_argument("--yes", action="store_true", help="실제로 삭제")
    p.set_defaults(fn=cmd_clean)

    p = sub.add_parser("sync", help="JSP·JS·CSS 등 바뀐 파일만 배포본에 복사")
    p.add_argument("target", nargs="?")
    p.add_argument("-n", "--dry-run", action="store_true")
    p.set_defaults(fn=cmd_run)

    p = sub.add_parser("logs", help="로그 끝부분")
    p.add_argument("target", nargs="?")
    p.add_argument("-n", "--lines", type=int, default=80)
    p.add_argument("--build-log", action="store_true")
    p.add_argument("--app", action="store_true", help="Tomcat localhost 로그 (앱 기동 실패 원인)")
    p.set_defaults(fn=cmd_logs)

    argv = sys.argv[1:]
    if "--opts" in argv[:-1]:  # JVM 옵션은 '-'로 시작해 argparse가 옵션으로 오인한다
        i = argv.index("--opts")
        argv[i:i + 2] = [f"--opts={argv[i + 1]}"]
    args = ap.parse_args(argv)
    try:
        return args.fn(args) or 0
    except WasError as err:
        print(f"오류: {err}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
