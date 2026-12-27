"""was.py 시험. 임시 HOME·WAS_ROOT와 가짜 Tomcat·JDK만 쓰므로 실제 ~/was와 떠 있는 서버를 건드리지 않는다.

Linux가 아니면 안내를 내고 끝나는지만 확인한다.
"""
import hashlib
import io
import json
import os
import shutil
import socket
import subprocess
import sys
import tarfile
import tempfile

WAS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "plugins", "was", "skills", "was", "scripts", "was.py")
failed = 0


def check(name, ok, detail=""):
    global failed
    print(("PASS " if ok else "FAIL ") + name + ("" if ok else f"\n{detail}"))
    failed += not ok


if not sys.platform.startswith("linux"):
    r = subprocess.run([sys.executable, WAS, "list"], capture_output=True, text=True)
    check("Linux가 아니면 안내하고 끝난다", r.returncode == 1 and "Linux" in r.stderr and "Traceback" not in r.stderr, r.stderr)
    sys.exit(bool(failed))

TMP = os.path.realpath(tempfile.mkdtemp(prefix="was-test-"))
ROOT = os.path.join(TMP, "was")
ENV = {"HOME": TMP, "WAS_ROOT": ROOT, "PATH": "/usr/bin:/bin", "LANG": "C.UTF-8", "PYTHONUTF8": "1",
       "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_NOSYSTEM": "1"}


def was(*args, cwd=TMP):
    r = subprocess.run([sys.executable, WAS, *args], capture_output=True, text=True, env=ENV, cwd=cwd)
    return r.returncode, r.stdout + r.stderr


def put(p, text, mode=0o644):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8") as f:
        f.write(text)
    os.chmod(p, mode)


def get(p):
    with open(p, encoding="utf-8") as f:
        return f.read()


def show(target):
    return json.loads(was("show", target)[1])


def free_port():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


SERVER_XML = """<Server port="8005" shutdown="SHUTDOWN">
  <!-- <Connector port="1111" protocol="HTTP/1.1"/> -->
  <Connector port="8080" protocol="HTTP/1.1" redirectPort="8443" />
</Server>
"""
# 진짜 Tomcat처럼 -Dcatalina.base를 명령줄에 단 프로세스를 띄우고 기동 완료 로그를 남긴다.
CATALINA = f"""#!/bin/sh
mkdir -p "$CATALINA_BASE/logs"
nohup {sys.executable} -c 'import time; time.sleep(120)' "-Dcatalina.base=$CATALINA_BASE" >/dev/null 2>&1 &
echo "INFO [main] org.apache.catalina.startup.Catalina.start Server startup" >> "$CATALINA_BASE/logs/catalina.out"
"""


def make_archive():
    p = os.path.join(ROOT, "tomcat", "base", "apache-tomcat-9.0.1.tar.gz")
    os.makedirs(os.path.dirname(p))
    with tarfile.open(p, "w:gz") as t:
        for name, text, mode in (("conf/server.xml", SERVER_XML, 0o644), ("bin/catalina.sh", CATALINA, 0o755),
                                 ("webapps/ROOT/index.jsp", "tomcat", 0o644)):
            info = tarfile.TarInfo("apache-tomcat-9.0.1/" + name)
            info.size, info.mode = len(text.encode()), mode
            t.addfile(info, io.BytesIO(text.encode()))
    return p


def make_source():
    src = os.path.join(TMP, "src")
    put(os.path.join(src, "app.properties"), "path=C:/old\nother=1\n")
    put(os.path.join(src, "src/main/webapp/a.jsp"), "v1")
    # WAR를 만드는 빌드 명령
    put(os.path.join(src, "build.py"), "import zipfile\nz = zipfile.ZipFile('app.war', 'w')\n"
        "z.write('app.properties', 'WEB-INF/classes/app.properties')\nz.write('src/main/webapp/a.jsp', 'a.jsp')\nz.close()\n")
    put(os.path.join(src, ".gitignore"), "app.war\n")
    for c in (["init", "-q", "-b", "main"], ["add", "."],
              ["-c", "user.name=t", "-c", "user.email=t@example.com", "commit", "-qm", "init"]):
        subprocess.run(["git", *c], cwd=src, env=ENV, check=True)
    return src


def main():
    # 다른 OS 흉내: 가져오기 오류 대신 안내
    r = subprocess.run([sys.executable, "-c", "import runpy, sys; sys.platform = 'win32'; "
                        "runpy.run_path(sys.argv[1], run_name='__main__')", WAS], capture_output=True, text=True, env=ENV)
    check("Linux가 아니면 안내하고 끝난다", r.returncode == 1 and "WSL" in r.stderr and "Traceback" not in r.stderr, r.stderr)

    code, out = was("list")
    check("빈 목록", code == 0 and "등록된 WAS가 없습니다" in out, out)

    jdk = os.path.join(TMP, "jdk")
    put(os.path.join(jdk, "bin", "java"), "#!/bin/sh\n", 0o755)
    src = make_source()
    create = ("create", "--project", "shop", "--source", src, "--java-home", jdk)
    code, out = was(*create, "--name", "main")
    check("압축 파일이 없으면 둘 위치를 알려 준다", code == 1 and "--archive" in out, out)

    archive = make_archive()
    put(archive + ".sha512", "0" * 128)
    code, out = was(*create, "--name", "main")
    check("sha512가 다르면 만들지 않는다", code == 1 and "sha512" in out, out)
    with open(archive, "rb") as f:
        put(archive + ".sha512", hashlib.sha512(f.read()).hexdigest() + " *x")

    prop = "WEB-INF/classes/app.properties"
    code, out = was(*create, "--name", "main", "--build", f"{sys.executable} build.py", "--artifact", "app.war",
                    "--set", prop + ":path={app}/data", "--opts", "-Denv=dev")
    check("create", code == 0, out)
    code, out = was("create", "--project", "shop", "--name", "feature/a", "--source", src, "--from", "shop/main")
    check("create --from (이름의 /는 -)", code == 0 and "shop/feature-a" in out, out)
    a, b = show("shop/main"), show("shop/feature-a")
    ports = [a["http_port"], a["shutdown_port"], b["http_port"], b["shutdown_port"]]
    check("포트가 서로 겹치지 않는다", len(set(ports)) == 4 and None not in ports, ports)
    check("--from이 빌드·치환·JVM 옵션을 복사한다", b["build"] == a["build"] and b["patches"] == a["patches"]
          and "-Denv=dev" in get(os.path.join(b["base"], "bin", "setenv.sh")), b)
    check("problems 없음", not a["problems"] and not b["problems"], (a["problems"], b["problems"]))
    code, out = was("set", "shop/feature-a", "--port", str(a["http_port"]))
    check("다른 WAS의 포트로 바꾸지 못한다", code == 1 and show("shop/feature-a")["http_port"] == b["http_port"], out)

    code, out = was("start", "shop")
    check("대상이 여러 개면 고르지 않고 오류", code == 1 and "여러 개" in out, out)

    # 빌드·배포·기동
    code, out = was("up", "shop/main")
    root = os.path.join(a["base"], "webapps", "ROOT")
    check("up", code == 0 and "기동 완료" in out, out)
    check("배포본만 치환한다", f"path={root}/data" in get(os.path.join(root, prop))
          and "path=C:/old" in get(os.path.join(src, "app.properties")), out)
    check("이전 배포본을 남긴다", os.path.exists(os.path.join(a["base"], ".previous", "ROOT", "index.jsp")))
    check("배포본 커밋을 안다", show("shop/main")["deployed"]["branch"] == "main", show("shop/main"))

    code, out = was("start", "shop/feature-a")
    check("두 번째 WAS 기동", code == 0, out)
    keep = show("shop/feature-a")["running_pids"]
    put(os.path.join(src, "build.py"), "raise SystemExit(1)\n")
    before = show("shop/main")["running_pids"]
    code, out = was("up", "shop/main")
    check("빌드가 실패하면 실행 중인 서버를 그대로 둔다",
          code == 1 and before and show("shop/main")["running_pids"] == before, out)
    code, out = was("remove", "shop/main")
    check("실행 중이면 등록 해제하지 않는다", code == 1, out)

    put(os.path.join(src, "src/main/webapp/a.jsp"), "v2")
    code, out = was("sync", "shop/main", "-n")
    check("sync -n은 복사하지 않는다", code == 0 and get(os.path.join(root, "a.jsp")) == "v1", out)
    code, out = was("sync", "shop/main")
    check("sync", code == 0 and get(os.path.join(root, "a.jsp")) == "v2", out)

    code, out = was("stop", "shop/main")
    check("stop은 그 WAS만 내린다", code == 0 and not show("shop/main")["running_pids"]
          and keep and show("shop/feature-a")["running_pids"] == keep, out)

    code, out = was("clean", "shop/main")
    check("clean은 보여 주기만 한다", code == 0 and os.path.isdir(os.path.join(a["base"], ".previous")), out)
    code, out = was("clean", "--yes")
    check("대상 없는 clean --yes는 거부한다", code == 1, out)
    code, out = was("clean", "shop/main", "--yes")
    check("clean --yes", code == 0 and not os.path.exists(os.path.join(a["base"], ".previous"))
          and os.path.isdir(root), out)

    # cmd 유형
    port = free_port()
    code, out = was("add", "cmd", "--project", "web", "--name", "dev", "--cwd", TMP, "--port", str(port),
                    "--cmd", f"{sys.executable} -m http.server $PORT --bind 127.0.0.1", "--env", f"PORT={port}")
    check("add cmd", code == 0, out)
    code, out = was("start", "web/dev")
    check("cmd 기동과 포트 확인", code == 0 and f"localhost:{port}" in out, out)
    code, out = was("list")
    check("list", code == 0 and "실행중" in out and "중지" in out, out)
    code, out = was("restart", "web/dev")
    check("restart", code == 0 and "기동 완료" in out, out)
    code, out = was("stop", "web/dev")
    check("cmd 중지", code == 0 and not show("web/dev")["running_pids"], out)
    with socket.socket() as s:
        s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        s.bind(("127.0.0.1", port))
        s.listen()
        code, out = was("start", "web/dev")
        check("등록되지 않은 프로세스가 쓰는 포트면 기동하지 않는다", code == 1 and "이미 사용 중" in out, out)

    put(os.path.join(ROOT, "logs", "web-dev.log"), "db.password=s3cr3t\nurl=jdbc:oracle:thin:@h\n")
    code, out = was("logs", "web/dev")
    check("로그의 비밀 값을 가린다", code == 0 and "s3cr3t" not in out and "oracle" not in out, out)

    was("stop", "shop/feature-a")
    code, out = was("remove", "shop/main")
    check("등록 해제해도 파일은 남는다", code == 0 and os.path.isdir(a["base"]), out)
    code, out = was("scan")
    check("scan이 미등록 Tomcat을 찾는다", code == 0 and a["base"] in out, out)


try:
    main()
finally:
    for wid in ("shop/main", "shop/feature-a", "web/dev"):
        was("stop", wid)
    shutil.rmtree(TMP, ignore_errors=True)
print(f"실패 {failed}건" if failed else "모두 통과")
sys.exit(bool(failed))
