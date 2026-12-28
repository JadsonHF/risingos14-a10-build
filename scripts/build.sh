#!/usr/bin/env bash
# RisingOS 1.4 Elysium (Android 13) - Galaxy A10 (a10/exynos7885)
# Roda no runner do GitHub Actions (ou numa maquina com disco/RAM de sobra).
# NAO roda na VM do Muse (6 GB RAM / disco apertado).
set -euo pipefail

KIT_DIR="${KIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
WORKDIR="${WORKDIR:-$HOME/risingos14}"
VARIANT="${VARIANT:-userdebug}"
JOBS="${JOBS:-2}"
# O workflow (.github/workflows/build.yml) exporta JOBS=4, que sobrescrevia
# o default acima: a run #24 compilou em -j4, nao -j2, e morreu no mesmo
# aapt2 da #23. Forcar o paralelismo do build aqui (sync continua no JOBS
# do workflow, que e rapido e nao estoura RAM).
# Run #29/#30: -j2 chegou a 52% (75141/142525) em ~3h14 so de compilacao;
# no mesmo ritmo fechar passa de 6h, e job do GitHub morre em 6h
# (timeout-minutes: 360) mesmo sem erro. -j4 morreu calado a 38% nas
# #23/#24 (suspeita de OOM, nunca provada; swap extra era 8 GB na epoca,
# depois caiu pra 4 GB no workflow). -j3 e o meio-termo nunca testado:
# se render ~30-40% a mais, compilacao cai pra ~4h30 e sobra margem.
# Risco honesto: pode voltar a morte calada por RAM. Mitigacao no mesmo
# pacote: swap extra de 4 GB criado no script apos a poda (workflow 4 GB
# + script 4 GB = 8 GB extras, sem precisar colar workflow novo).
# Run #31 (2026-12-26): -j3 chegou a 70% (100076/142525) e morreu calado
# em libwilhelm IAutomaticGainControl.o, sem erro do compilador e sem
# "Killed" no log (assinatura de OOM kill do clang, como -j4 a 38%).
# Tempos (UTC do runner): mka 11:49, 40% as 13:54 (2h05), morte 16:06
# (4h17 de compilacao). Ritmo caindo: 19%/h -> 13,6%/h; os 30% restantes
# levariam >=2h12, compilacao >=6h29, job >=6h50 com sync/setup: mesmo
# sem OOM, morria no teto de 6h. E -j3 nao rendeu mais que o -j2 da #29
# (52% em 3h14). Conclusao: uma run so nao fecha; a saida e ccache
# persistido entre runs (actions/cache no workflow, Jadson cola o YAML):
# a 1a run com ccache banca os objetos, a 2a reaproveita e so compila o
# resto. BUILD_JOBS volta a 2 (mesmo ritmo observado, menos pico de RAM)
# e o mka ganha watchdog de 5h15: se nao fechar, falha controlada ANTES
# do teto de 6h, pra dar tempo de salvar o cache e subir o log (timeout
# do job cancela tudo e pode perder o cache).
# Run #32 (2026-12-26): o watchdog nasceu quebrado: `timeout 18900 mka`
# falhou com "timeout: failed to run command 'mka': No such file or
# directory", exit 127, compilacao nem comecou e o ccache ficou 0/9G.
# mka e FUNCAO do shell (build/envsetup.sh), nao executavel no PATH;
# o timeout do coreutils so executa binario. Exportar a funcao
# (export -f mka + bash -c) nao resolve limpo: mka depende de outras
# funcoes/variaveis do envsetup (lunch, TOP, ANDROID_BUILD_TOP...), e
# re-source + lunch num bash -c filho custa minutos e o TERM do
# timeout cairia so no bash, com ninja/soong orfaos escrevendo no
# ccache durante o save. Correcao: watchdog proprio no script --
# mka em background (fork do shell atual, funcao e ambiente
# preservados) com set -m pra ganhar process group proprio; estourou
# o prazo, TERM no grupo inteiro (soong/ninja/clang), 60s de graca,
# KILL no grupo, rc 124 igual ao timeout. ccache/# Run #36 (2026-12-27): guarda de disco parou controlado (rc 125,
# 6.0G livres) com out/ 56G, prebuilts 28G, ccache 3.3G, .repo 1.4G.
# A poda pos-analise liberou MAIS que o estimado (prebuilts 50G->28G,
# ~22G), mas o out/ cresceu mais: source pos-poda ~50G + out/ 56G +
# ccache/swap/base do runner nao cabem em 146G, e o pico de
# empacotamento (imagens+target-files+OTA) ainda nem chegou. Hits
# novos da run ~86% (cumulativo 66.77%): tempo nao e mais o problema,
# so disco. Correcao: (1) poda pos-analise mais fina -- prebuilts em
# profundidade 4/3/2/1 (gradle-plugin 3.9G, maven_repo, misc,
# module_sdk, vndk, tools so mantinham a arvore inteira por uma
# referencia), protegendo toolchain com caminho implicito (clang,
# jdk, go, rust, sdk current/tools, build-tools, kernel-build-tools,
# gcc, ndk); (2) external/* sem referencia e cts/test/platform_testing
# inteiros pos-analise (log da #31: so referencias de parse de
# Android.mk, nada executado no bacon); (3) symbols/ (copias
# unstripped, nao entram no zip bacon/target-files) apagado em loop
# so sob pressao de disco (<12G livres, arquivos >10min); (4)
# diagnostico du detalhado pra proxima auditoria nao chutar.
# WITH_DEXPREOPT avaliado e NAO aplicado: economia estimada
# ~0.5-1.5G e piora primeira subida/uso no A10 de 2GB.
BUILD_JOBS=2/swap
# intactos. Detalhe pego no teste falso: kill -0 em filho terminado
# (zumbi ate o wait) retorna sucesso, entao "vivo" se checa pelo
# estado em /proc, nao so kill -0.
# Run #33 (2026-12-26): primeira run com ccache de verdade morreu de
# DISCO CHEIO (No space left on device ate no log do runner). Contas
# dos logs: pos-sync 23G livres, poda .repo 26G->1.4G libera pra 46G;
# swap extra de 8 GB do script deixou 38G no inicio do mka (print da
# #32) e o ccache crescendo ate o teto de 9G espremeu o out/ pra
# ~29G -- na #31, sem ccache, o out/ tinha 42G e chegou a 70% sem
# morrer de disco. Correcao de espaco: ccache teto 9G->6G e swap
# extra do script 8->4 GB (swap total ~10 GiB, igual a #31, mas
# agora em -j2 com pico de RAM menor): inicio do mka com ~42G livres
# e teto de ccache de 6G = ~36-39G pro out/, +7-10G de folga vs #33.
# Nada de cortar prebuilts: remoteexecution-client/abi-dumps/rust
# grandes, mas cortes assim quebraram a analise do Soong repetidas
# vezes (auditorias 2026-12-19/#28). E o watchdog ganha guarda de
# disco: livre <6G, mata o grupo de forma controlada (rc 125) ANTES
# do runner morrer sem log, deixando espaco pra salvar ccache/log.
# Run #34 (2026-12-27): guarda de disco funcionou (parada controlada
# rc 125, 5.1G livres, log salvo) e o ccache da #33 foi reaproveitado
# (hits 22.86%, 12939/56610; cache 3.97/6G), mas o disco encheu em
# ~54% (76757/142525). Contas: inicio do mka com ~38-42G livres
# (46G pos-poda, menos swap extra 4 GB e o ccache restaurado), fim
# com 5.1G: out/ + crescimento do ccache consumiram ~33-37G em 54%.
# Na #31, sem ccache, 42G chegaram a 70% sem morrer de disco; o
# ccache duplica objeto (out/*.o + cache comprimido) e come a folga.
# Faltam os 46% restantes + empacotamento (imagens/OTA/target-files
# coexistindo): precisa de ~15-25G a mais. /mnt e o MESMO disco
# (df /mnt = /dev/root 146G nos logs), nao ha volume separado pra
# mover ccache/out. Correcao: poda pos-analise de prebuilts sem uso
# no bacon (funcao prune_unused_prebuilts abaixo, ~17-20G), teto do
# ccache 6G->4G (fim da #34 ja estava em 3.97G; teto menor impede
# crescer mais 2G) e compressao nivel 3. Apagar intermediates do
# out/ durante o build foi descartado: .o pode ser reusado em outro
# link da mesma run e o ninja nao recheca saida apagada no meio.
# Run #35 (2026-12-27): poda pos-analise estreou e matou o build a
# 30% (43823/142525) em ~20min (ccache hits 52.92%, otimo):
# license_metadata.pb.go "could not import
# google.golang.org/protobuf/reflect/protoreflect (file not found)"
# e idem runtime/protoimpl. Causa: a remocao forcada de
# out/host/linux-x86/bin/go. O fonte do modulo
# google.golang.org/protobuf mora em external/golang-protobuf
# (bootstrap_go_package golang-protobuf-reflect-protoreflect /
# -runtime-protoimpl, deps do license_metadata_proto em
# build/soong/compliance), fora da poda; mas os .a compilados
# desses pacotes vivem em out/host/linux-x86/bin/go/<modulo>/pkg/
# google.golang.org/protobuf/... e ferramentas host do ninja
# principal (build_license_metadata e outras blueprint_go_binary/
# bootstrap_go_package) ainda compilam/linkam contra esses .a
# DURANTE o build, nao so no bootstrap/analise. Apagar bin/go apos
# a analise quebra qualquer pacote Go ainda nao compilado.
# prebuilts/go ja era protegido e nao foi o problema. Correcao:
# tirar out/host/linux-x86/bin/go da lista forcada (ganho de disco
# quase todo mantido: os forcados grandes sao remoteexecution-
# client/abi-dumps/android-emulator, ~17G).
BUILD_JOBS=2
MKA_TIMEOUT_SECS=18900
ARTIFACTS="${ARTIFACTS:-$KIT_DIR/artifacts}"
MANIFEST_URL="https://github.com/RisingOS-XTI/android"
MANIFEST_BRANCH="thirteen"

mkdir -p "$WORKDIR" "$ARTIFACTS"
cd "$WORKDIR"

# Libera disco extra do runner (toolcaches que nao usamos)
sudo apt-get clean 2>/dev/null || true
sudo rm -rf /var/cache/apt/archives/*.deb /opt/hostedtoolcache /usr/local/share/powershell /usr/share/swift /usr/local/.ghcup /opt/az /opt/google/chrome /opt/microsoft /usr/lib/jvm /usr/share/gradle /usr/local/julia* /usr/share/miniconda /home/runner/.rustup /home/runner/.cargo /usr/local/lib/node_modules /opt/codeql /usr/local/share/vcpkg /home/runner/.dotnet /var/lib/apt/lists/* 2>/dev/null || true
echo "== disco/memoria antes =="
df -h . || true
free -h || true

# --- repo init -------------------------------------------------------------
# Grupos fora: qcom e pixel-extra nao servem pro Exynos e pesam muito.
# NAO excluir -cts/-vts: projetos desses grupos definem module types/
# defaults/python libs usados por Android.bp mantidos (csuite_test,
# cts_defaults, VtsHalTargetTestDefaults, six...) e o soong quebra na
# analise mesmo sem compilar teste nenhum.
# mips/darwin/notdefault fora como nos builds GSI da epoca.
if [ ! -d .repo ]; then
  repo init -u "$MANIFEST_URL" -b "$MANIFEST_BRANCH" --git-lfs --depth=1 \
    --no-use-superproject --partial-clone --clone-filter=blob:none \
    -g default,-mips,-darwin,-notdefault,-qcom,-pixel-extra
fi

mkdir -p .repo/local_manifests
cp "$KIT_DIR/local_manifests/risingos14-a10.xml" .repo/local_manifests/

# --- sync ------------------------------------------------------------------
# Shallow + current-branch pra caber no runner. Uma retentativa simples,
# sync de ROM velha costuma falhar em projeto solto.
# Run #26 (2026-12-21): HTTP 429 do GitHub no checkout de
# prebuilts/maven_repo/android (fetch promisor do partial-clone) com
# sync -j4; a retentativa unica apos 30s passou, mas 429 e rate limit:
# paralelismo menor + backoff crescente e mais seguro que insistir
# rapido. SYNC_JOBS forcado aqui (workflow exporta JOBS=4, vale so
# como registro; nao precisa colar workflow novo no GitHub).
# --fail-fast: sem ele a #26 gastou ~5 min entre o 429 e o sync
# declarar falha; com ele a retentativa comeca logo.
SYNC_JOBS=2
sync_tree() {
  repo sync -q -c --no-clone-bundle --optimized-fetch --prune --force-sync \
    --no-tags --fail-fast -j"$1"
}
sync_ok=0
for attempt in 1 2 3 4 5; do
  if [ "$attempt" -le 3 ]; then jobs="$SYNC_JOBS"; else jobs=1; fi
  echo "sync tentativa $attempt/5 (-j$jobs)"
  if sync_tree "$jobs"; then sync_ok=1; break; fi
  case "$attempt" in
    1) wait_s=60 ;; 2) wait_s=120 ;; 3) wait_s=240 ;; 4) wait_s=480 ;;
    *) wait_s=0 ;;
  esac
  if [ "$wait_s" -gt 0 ]; then
    echo "sync falhou (429?), aguardando ${wait_s}s antes de retentar"
    sleep "$wait_s"
  fi
done
[ "$sync_ok" = "1" ] || { echo "ERRO: sync falhou apos 5 tentativas" >&2; exit 1; }

echo "== disco depois do sync =="
df -h . || true
du -sh .repo .repo/projects .repo/project-objects 2>/dev/null || true
# Diagnostico pra proxima auditoria nao chutar onde o disco foi:
# run #26 tinha so 23G livres pos-sync (antes da restauracao de
# cts/vts/prebuilts pesados em 2026-12-19 eram 67G).
du -sh prebuilts cts test external frameworks packages vendor kernel \
  2>/dev/null | sort -rh || true
du -sh prebuilts/* 2>/dev/null | sort -rh | head -15 || true

# Fase 2: apaga peso pos-sync que o bacon nao usa
# prebuilts/sdk/tools e abi-dumps sao usados na analise do Soong, manter
df -h . || true

# Clang padrao da source e r450784d (soong cc/config); outras versoes pesam GBs
find prebuilts/clang/host/linux-x86 -maxdepth 1 -type d -name 'clang-r*' ! -name 'clang-r450784d' -exec rm -rf {} + 2>/dev/null || true
df -h . || true

# Poda do .repo (definida aqui, executada so depois do lunch, antes do
# mka: envsetup/roomservice ainda podem querer sync). Apagar o .repo
# inteiro ja quebrou o build do kernel (rev-parse --verify
# HEAD^{commit} no Eureka-Kernel, run de 2026-12-19). O grosso dos
# 26G do .repo fica em .repo/project-objects (packs); a working tree
# ja esta checkoutada.
#
# Run #28 (2026-12-25): a poda antiga (rm -rf dos project-objects,
# preservando so o kernel) liberou 26G -> 1.3G (47G livres), a
# compilacao passou de 0%, mas morreu em 1% (2284/142525) na regra
# build-manifest.xml: ela roda `repo manifest -o - -r`, que faz
# rev-parse HEAD^{commit} em TODOS os projetos do manifesto, e sem
# os objetos isso e "fatal: not a git repository" (android_development).
# Era a incerteza registrada na auditoria #26, confirmada.
# Manter so HEAD/refs nao basta: HEAD^{commit} exige o objeto commit
# presente (testado localmente: rev-parse HEAD passa sem objeto,
# HEAD^{commit} nao).
#
# Correcao (a)+(b), mantendo o ganho de disco:
# (a) gerar o build-manifest.xml ANTES da poda, com o comando exato
#     da regra, no caminho intermediates que o ninja espera; se o
#     ninja considerar a saida atualizada, nem reroda a regra.
# (b) podar so os packs/objetos soltos de project-objects (kernel
#     Eureka intacto), preservando o esqueleto (HEAD/config/refs/
#     packed-refs) e reinserindo como objeto solto o commit do HEAD
#     de cada projeto (centenas de bytes por projeto): assim
#     rev-parse HEAD^{commit} e o proprio `repo manifest -r`
#     continuam funcionando mesmo se a regra rerodar.
# Fail-fast pos-poda: rev-parse do kernel + `repo manifest -r`
# completo (o consumidor exato que quebrou na #28).
# Incerteza que continua: git log/changelog de outros projetos sai
# vazio ou falha tolerada sem historico (na #28 "Generating
# changelogs" passou apos a poda); algum consumidor futuro de
# historico completo pode aparecer mais adiante no build.
# Opcao (c) descartada: apagar prebuilts grandes pos-sync
# (remoteexecution-client/rust/abi-dumps/gradle-plugin) ja quebrou
# a analise do Soong repetidamente quando cortados (csuite_test,
# vndk, sdk/tools, abi-dumps); sem evidencia de seguranca, nao mexer.
prune_repo_objects() {
  [ "${PRUNE_REPO:-0}" = "1" ] || return 0
  # (a) build-manifest antes da poda, comando identico ao da regra.
  local manifest_out="out/target/product/a10/obj/ETC/build-manifest_intermediates/build-manifest.xml"
  mkdir -p "$(dirname "$manifest_out")"
  echo "== gerando build-manifest.xml antes da poda =="
  GIT_NO_LAZY_FETCH=1 python3 .repo/repo/repo manifest -o - -r \
    | grep -Ev "proprietary_" > "$manifest_out" \
    || { echo "ERRO: repo manifest -r falhou ANTES da poda" >&2; exit 1; }
  [ -s "$manifest_out" ] && grep -q '<manifest' "$manifest_out" \
    || { echo "ERRO: build-manifest.xml gerado vazio/invalido" >&2; exit 1; }
  echo "build-manifest.xml pre-gerado: $(wc -c < "$manifest_out") bytes"
  echo "== podando packs de .repo/project-objects (kernel e HEADs preservados) =="
  du -sh .repo .repo/project-objects 2>/dev/null || true
  python3 - <<'PYEOF'
import os, pathlib, shutil, subprocess, sys, zlib

env = dict(os.environ, GIT_NO_LAZY_FETCH="1")

def git(gitdir, *args):
    return subprocess.run(
        ["git", "--git-dir=%s" % gitdir, *args],
        capture_output=True, env=env)

# Coleta (objects_real, sha) -> bytes crus do commit do HEAD de cada
# projeto, via .repo/projects (work_git que o repo manifest consulta;
# objects e symlink pra dentro de project-objects).
records = {}
gitdirs = []
for dirpath, dirnames, _ in os.walk(".repo/projects"):
    if dirpath.endswith(".git"):
        gitdirs.append(pathlib.Path(dirpath))
        dirnames[:] = []
sem_head = []
for gd in gitdirs:
    r = git(gd, "rev-parse", "HEAD")
    if r.returncode != 0:
        sem_head.append(str(gd))
        continue
    sha = r.stdout.decode().strip()
    c = git(gd, "cat-file", "commit", sha)
    if c.returncode != 0:
        print("ERRO: cat-file commit %s em %s falhou" % (sha, gd),
              file=sys.stderr)
        sys.exit(1)
    objects = os.path.realpath(gd / "objects")
    records[(objects, sha)] = c.stdout
print("projetos com HEAD coletado: %d (sem HEAD: %d)"
      % (len(gitdirs) - len(sem_head), len(sem_head)))
if sem_head:
    print("sem HEAD (ignorados): %s" % ", ".join(sem_head[:10]))

# Poda packs e objetos soltos de project-objects, exceto o kernel.
# Esqueleto (HEAD/config/refs/packed-refs/objects/info) fica.
podados = 0
for dirpath, dirnames, _ in os.walk(".repo/project-objects"):
    if not dirpath.endswith(".git"):
        continue
    dirnames[:] = []
    if "eureka-kernel" in dirpath.lower():
        continue
    objects = pathlib.Path(dirpath) / "objects"
    if not objects.is_dir():
        continue
    podados += 1
    for sub in objects.iterdir():
        if sub.name == "pack" and sub.is_dir():
            for f in sub.iterdir():
                if f.is_file():
                    f.unlink()
        elif len(sub.name) == 2 and sub.is_dir():
            shutil.rmtree(sub, ignore_errors=True)
print("project-objects podados: %d (kernel preservado)" % podados)

# Reinsere o commit do HEAD como objeto solto (o kernel ja tem tudo).
for (objects, sha), raw in records.items():
    if "eureka-kernel" in objects.lower():
        continue
    dest = pathlib.Path(objects) / sha[:2] / sha[2:]
    if dest.exists():
        continue
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(zlib.compress(b"commit %d\0" % len(raw) + raw))
    dest.chmod(0o444)

# Fail-fast: HEAD^{commit} de todos os projetos tem que resolver.
falhas = []
for gd in gitdirs:
    r = git(gd, "rev-parse", "--verify", "--quiet",
            "--end-of-options", "HEAD^{commit}")
    if r.returncode != 0 and str(gd) not in sem_head:
        falhas.append(str(gd))
if falhas:
    print("ERRO: HEAD^{commit} nao resolve apos poda em: %s"
          % ", ".join(falhas[:10]), file=sys.stderr)
    sys.exit(1)
print("HEAD^{commit} OK em todos os projetos apos poda")
PYEOF
  du -sh .repo 2>/dev/null || true
  df -h . || true
  # Fail-fast: se a poda quebrou o rev-parse do kernel, melhor saber
  # agora que na compilacao do kernel horas depois.
  git -C kernel/samsung/exynos7885 rev-parse --verify 'HEAD^{commit}' \
    || { echo "ERRO: rev-parse do kernel quebrou apos poda do .repo" >&2; exit 1; }
  echo "rev-parse do kernel OK apos poda"
  # Fail-fast no consumidor exato da #28: repo manifest -r pos-poda.
  GIT_NO_LAZY_FETCH=1 python3 .repo/repo/repo manifest -o - -r > /dev/null \
    || { echo "ERRO: repo manifest -r quebrou apos poda do .repo" >&2; exit 1; }
  echo "repo manifest -r OK apos poda"
}

# --- patches de compatibilidade --------------------------------------------
# Produto manual: o gerador da Eureka procura vendor/rising/config/rising.mk,
# mas na 1.4 o vendor esta em vendor/lineage. rising_a10.mk ja amarra
# full_a10 + common_full_phone (que inclui rising.mk/version.mk 1.4).
# Apps/extras da RisingOS restaurados em 2026-12-19 (Backgrounds,
# DesktopMode, GameSpace, ParallelSpace, OmniJaws, Updater, VncFlinger,
# rising-prebuilts, pixel-framework e pacotes Google/Pixel): os
# PRODUCT_PACKAGES/inherit originais do vendor 1.4 ficam intactos, com
# uma excecao: BtHelper e RepainterServicePriv nao tem modulo definido
# em nenhum projeto que sincroniza (vinham do vendor/gms removido e/ou
# de projeto qcom excluido); sem eles a analise nao depende do EPPE
# desligado (TARGET_DISABLE_EPPE=true) pra nao quebrar.
sed -i -e '/^[[:space:]]*BtHelper[[:space:]]*$/d' \
       -e '/^[[:space:]]*RepainterServicePriv[[:space:]]*\\[[:space:]]*$/d' \
  vendor/lineage/config/rising.mk
# Fail-fast: se o formato das linhas mudar, o sed nao pode falhar calado
# e deixar pacote sem modulo pra analise do Soong quebrar horas depois.
# (A linha de comentario "# BtHelper" nao casa: exige inicio so com espacos.)
if grep -Eq '^[[:space:]]*(BtHelper|RepainterServicePriv)([[:space:]]|\\|$)' \
     vendor/lineage/config/rising.mk; then
  echo "ERRO: BtHelper/RepainterServicePriv ainda em vendor/lineage/config/rising.mk" >&2
  grep -nE '^[[:space:]]*(BtHelper|RepainterServicePriv)' vendor/lineage/config/rising.mk >&2
  exit 1
fi
echo "rising.mk sem BtHelper/RepainterServicePriv confirmado"


# Confere se o vendor pinado e mesmo 1.4 Elysium antes de gastar horas.
grep -q "RISING_VERSION := 1.4" vendor/lineage/config/version.mk
grep -q "RISING_CODENAME := Elysium" vendor/lineage/config/version.mk
echo "vendor/lineage = RisingOS 1.4 Elysium confirmado"

# Kernel inline Eureka R15_rom: defconfig do a10 tem que existir.
test -f kernel/samsung/exynos7885/arch/arm64/configs/exynos7885-a10_defconfig
echo "kernel Eureka R15_rom + exynos7885-a10_defconfig presentes"

# --- ccache ----------------------------------------------------------------
# Run #31: ccache LIGADO de proposito. Com CCACHE_DIR valido (correcao
# da #27 abaixo) e actions/cache persistindo ~/.ccache entre runs, a
# compilacao que nao cabe em 6h se divide em duas runs. Sem o cache do
# workflow, ccache frio so adiciona overhead: o YAML novo e parte do
# pacote. Limite de cache do GitHub: 10 GB/repo; teto do ccache em
# 4G (run #33: 9G + swap 8 GB estouraram o disco; run #34: 6G ainda
# encheu em ~54% com cache em 3.97G; o export aqui
# sobrescreve o CCACHE_MAXSIZE=9G do env do workflow, sem colar YAML)
# com compressao pra caber (eviction LRU se passar).
export USE_CCACHE=1
unset CCACHE_DISABLE || true
export CCACHE_MAXSIZE=3G
export CCACHE_COMPRESS=1
export CCACHE_COMPRESSLEVEL=3
export CCACHE_EXEC="${CCACHE_EXEC:-/usr/bin/ccache}"
# Run #27 (2026-12-25): morreu no primeiro compile com
# "ccache: error: Failed to create directory /home/runner/.ccache/tmp:
# Not a directory". Dois fatos: (1) USE_CCACHE=0/CCACHE_DISABLE=1 NAO
# tiram o prefixo /usr/bin/ccache do comando gerado (vendor/lineage
# forca o wrapper no Soong) e o ccache ainda inicializa o diretorio
# antes de honrar o DISABLE; (2) $HOME/.ccache existia como ARQUIVO
# (workflow exporta CCACHE_DIR=/home/runner/.ccache e algo criou um
# arquivo nesse caminho). Desligar "de verdade" no Soong nao e
# confiavel aqui, entao a correcao robusta e garantir CCACHE_DIR
# como diretorio valido e gravavel: se for arquivo/symlink quebrado,
# remove; mkdir -p; e se mesmo assim nao for diretorio, cai pra uma
# pasta nova dentro do WORKDIR (que nos criamos e controlamos).
export CCACHE_DIR="${CCACHE_DIR:-$HOME/.ccache}"
if [ -e "$CCACHE_DIR" ] && [ ! -d "$CCACHE_DIR" ]; then
  echo "CCACHE_DIR=$CCACHE_DIR existe e nao e diretorio; removendo"
  rm -rf "$CCACHE_DIR"
fi
mkdir -p "$CCACHE_DIR" 2>/dev/null || true
if [ ! -d "$CCACHE_DIR" ] || [ ! -w "$CCACHE_DIR" ]; then
  echo "CCACHE_DIR=$CCACHE_DIR invalido; usando $WORKDIR/.ccache"
  export CCACHE_DIR="$WORKDIR/.ccache"
  rm -rf "$CCACHE_DIR"
  mkdir -p "$CCACHE_DIR"
fi
mkdir -p "$CCACHE_DIR/tmp"
# Fail-fast: provar agora que o ccache inicializa, nao no primeiro
# compile depois de sync+lunch+analise do Soong.
test -d "$CCACHE_DIR/tmp"
echo "CCACHE_DIR=$CCACHE_DIR (diretorio valido, tmp ok; ccache LIGADO, max $CCACHE_MAXSIZE)"
ccache -M "$CCACHE_MAXSIZE" >/dev/null 2>&1 || true
# Run #38: teto 4G->3G. O cache restaurado tinha 3.54G; sem cleanup
# o teto novo so limita crescimento futuro e nao libera nada agora.
# -c apaga os menos recentes ate caber no teto (~0.5G liberado ja,
# +1G de teto que nao cresce). Correcao nao depende de cache: miss
# so recompila. Custo honesto: se esta run falhar, a proxima tem
# hit um pouco menor.
ccache -c >/dev/null 2>&1 || true
ccache -s 2>/dev/null | head -20 || true
# O binario TEM que continuar existindo: apagar /usr/bin/ccache
# quebrou uma run em 0% (build chama o caminho absoluto). So confere.
if [ -x /usr/bin/ccache ]; then
  echo "ccache presente em /usr/bin/ccache (ligado, nao removido)"
else
  echo "AVISO: /usr/bin/ccache ausente; build pode falhar chamando o caminho" >&2
fi

# Vanilla, sem GMS (reforcado aqui alem do produto).
export WITH_GMS=false

# --- build -----------------------------------------------------------------
# lunch + mka com -j controlado (o riseup da RisingOS usa todos os cores
# e pode estourar a RAM do runner).
# shellcheck disable=SC1091
# vendorsetup da Eureka tenta clonar local_manifests que ja existe
# NOTA (auditoria 2026-12-19): NAO reescrever o cmd de
# generated_kernel_includes (vendor/lineage/build/soong/Android.bp) pra
# concreto. As variaveis $(PATH_OVERRIDE_SOONG) $(KERNEL_MAKE_CMD)
# $(KERNEL_MAKE_FLAGS) $(TARGET_KERNEL_SOURCE)
# O=$(KERNEL_BUILD_OUT_PREFIX)$(genDir) ARCH=$(KERNEL_ARCH)
# $(KERNEL_CROSS_COMPILE) sao expandidas pelo plugin lineage_generator
# a partir do namespace lineageVarsPlugin, definido em
# vendor/lineage/config/BoardConfigSoong.mk (via BoardConfigLineage.mk).
# A Eureka nao inclui BoardConfigLineage.mk em nenhum BoardConfig, entao
# o namespace nunca existia e cada run morria na proxima variavel
# desconhecida. O cmd concreto ("make -C ... O=$(genDir) ...") passava
# na analise (sobra so $(genDir), que o generator aceita), mas perdia
# make/HOSTCC/CROSS_COMPILE/PATH absolutos do upstream e provavelmente
# quebrava na execucao da regra. Correcao na causa: incluir
# BoardConfigLineage.mk no BoardConfig do a10 (depois do envsetup,
# abaixo), que tambem define lineageGlobalVars/lineageQcomVars/
# lineageNvidiaVars usados pelo resto do Android.bp e exporta
# TARGET_INIT_VENDOR_LIB da Eureka.
find device/samsung -name vendorsetup.sh -exec sed -i '/git clone.*local_manifests/d' {} + 2>/dev/null || true
# envsetup/lunch/mka referenciam variaveis nao definidas (TOP foi a primeira);
# manter +u durante todo o build, nao so no source.
set +u
source build/envsetup.sh
# vendorsetup roda repo sync e apaga os patches; copiar depois dele
cp "$KIT_DIR/patches/a10/rising_a10.mk" device/samsung/a10/rising_a10.mk
cp "$KIT_DIR/patches/a10/AndroidProducts.mk" device/samsung/a10/AndroidProducts.mk
ls -l device/samsung/a10/rising_a10.mk device/samsung/a10/AndroidProducts.mk
# Reaplica o sed do rising.mk caso o sync do vendorsetup tenha revertido
# vendor/lineage, com o mesmo fail-fast.
sed -i -e '/^[[:space:]]*BtHelper[[:space:]]*$/d' \
       -e '/^[[:space:]]*RepainterServicePriv[[:space:]]*\\[[:space:]]*$/d' \
  vendor/lineage/config/rising.mk
if grep -Eq '^[[:space:]]*(BtHelper|RepainterServicePriv)([[:space:]]|\\|$)' \
     vendor/lineage/config/rising.mk; then
  echo "ERRO: BtHelper/RepainterServicePriv voltou pra rising.mk apos envsetup" >&2
  exit 1
fi
# Causa raiz do unknown variable no generated_kernel_includes: incluir
# BoardConfigLineage.mk (BoardConfigKernel + BoardConfigSoong) no fim do
# BoardConfig do a10, depois do BoardConfigCommon da Eureka ja ter
# setado TARGET_KERNEL_SOURCE/TARGET_KERNEL_ARCH/TARGET_KERNEL_*_FLAGS.
# Idempotente e fail-fast: sem isso o lunch nem comeca.
test -f vendor/lineage/config/BoardConfigLineage.mk
test -f vendor/lineage/config/BoardConfigKernel.mk
test -f vendor/lineage/config/BoardConfigSoong.mk
grep -q "lineageVarsPlugin" vendor/lineage/config/BoardConfigSoong.mk
grep -q 'generated_kernel_includes' vendor/lineage/build/soong/Android.bp
if ! grep -qxF 'include vendor/lineage/config/BoardConfigLineage.mk' \
       device/samsung/a10/BoardConfig.mk; then
  printf '\n# RisingOS 1.4: define KERNEL_* + namespaces soong (lineageVarsPlugin etc.)\ninclude vendor/lineage/config/BoardConfigLineage.mk\n' \
    >> device/samsung/a10/BoardConfig.mk
fi
grep -qxF 'include vendor/lineage/config/BoardConfigLineage.mk' \
  device/samsung/a10/BoardConfig.mk
# Run #29 (2026-12-25): compilacao chegou a 52% (75141/142525) e
# morreu no recovery_sepolicy.cil: checkpolicy "unknown type
# hal_lineage_fastcharge_default" em
# device/samsung_slsi/sepolicy/common/vendor/hal_lineage_fastcharge_default.te:3
# (set_prop expandido). Aquele arquivo (Roynas lineage-20) e os
# irmaos hal_lineage_{health,powershare,touch}_default.te so
# REFERENCIAM os types; a declaracao (type ..._default, domain;
# hal_server_domain(...)) vive em
# device/lineage/sepolicy/common/vendor/hal_lineage_*_default.te
# (LineageOS android_device_lineage_sepolicy lineage-20.0 e o fork
# minaripenguin thirteen que o manifesto base ja sincroniza via
# snippets/lineage.xml). O projeto sincroniza, mas ninguem inclui o
# sepolicy.mk dele: no build/make (core/config.mk:1267-1273) esse
# include so acontece com LINEAGE_BUILD nao-vazio, e o envsetup so
# seta LINEAGE_BUILD pra produto lineage_*; o nosso e rising_a10.
# Mesmo motivo pelo qual o BoardConfigLineage.mk acima precisou de
# include manual (config.mk:360). Exportar LINEAGE_BUILD=a10
# ligaria os dois includes de uma vez, mas tambem outros caminhos
# lineage_* do build e duplicaria o BoardConfigLineage manual;
# correcao minima e no mesmo padrao: include manual da sepolicy
# common no fim do BoardConfig do a10 (depois do BoardConfigCommon,
# que ja incluiu samsung_slsi + hardware/samsung-ext). Sem o
# exynos/sepolicy.mk: nada referencia hal_lineage_livedisplay_exynos
# nesta arvore e ele aponta pra exynos/private e exynos/dynamic,
# que nao existem no fork sincronizado.
# BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE=ext4 no BoardConfigCommon =>
# TARGET_USES_PREBUILT_VENDOR_SEPOLICY nao vira true, entao o
# common/sepolicy.mk adiciona common/dynamic + common/vendor ao
# BOARD_VENDOR_SEPOLICY_DIRS (onde estao as declaracoes) e
# common/public + common/private ao system_ext.
test -f device/lineage/sepolicy/common/sepolicy.mk
grep -q '^type hal_lineage_fastcharge_default, domain;' \
  device/lineage/sepolicy/common/vendor/hal_lineage_fastcharge_default.te
if ! grep -qxF 'include device/lineage/sepolicy/common/sepolicy.mk' \
       device/samsung/a10/BoardConfig.mk; then
  printf '\n# RisingOS 1.4: sepolicy Lineage (types hal_lineage_*_default);\n# sem LINEAGE_BUILD o build/make nao inclui (run #29, 52%%)\ninclude device/lineage/sepolicy/common/sepolicy.mk\n' \
    >> device/samsung/a10/BoardConfig.mk
fi
grep -qxF 'include device/lineage/sepolicy/common/sepolicy.mk' \
  device/samsung/a10/BoardConfig.mk
echo "device/lineage/sepolicy/common incluido; hal_lineage_fastcharge_default declarado"
# Run #30 (2026-12-26): 52% de novo, recovery_sepolicy.cil, agora
# checkpolicy "duplicate entry for genfs entry (sysfs,
# /devices/platform/battery/power_supply/battery/batt_slate_mode)".
# Auditoria nas arvores sincronizadas: a duplicata NAO e da Lineage
# (dynamic/private dela nao tem essa entrada); e Eureka x SLSI, ambas
# incluidas pelo BoardConfigCommon (sepolicy.mk da SLSI + vendor da
# universal7885-common), com contexto IDENTICO
# (u:object_r:sysfs_battery_writable:s0):
#   device/samsung_slsi/sepolicy/common/vendor/genfs_contexts:27
#   device/samsung/universal7885-common/sepolicy/vendor/genfs_contexts:4
# Ela ja existia antes; na #29 o unknown type parou o checkpolicy
# antes de ele chegar na duplicata, mascarando o problema.
# Varredura completa das arvores incluidas (vendor/public/private da
# SLSI+teegris, samsung-ext, Eureka, Lineage common, system/sepolicy):
# essa e a UNICA duplicata de genfs; file/property/service/vndservice/
# seapp sem duplicata entre arvores, type/attribute/typealias sem
# declaracao duplicada. (hwservice_contexts tem 1 entrada identica
# entre lineage dynamic e vendor, que o include upstream sempre
# juntou; contextos nao sao compilados pelo checkpolicy.)
# Correcao robusta e generica: deduplicar genfs_contexts das arvores
# incluidas mantendo a primeira ocorrencia de (fs, path) e removendo
# so duplicatas com contexto identico (rotulo nao muda). Contexto
# divergente pra mesmo (fs, path) = fail-fast antes do lunch, nao
# escolher calado. Idempotente: rodar de novo nao remove nada.
python3 - <<'PYEOF'
import pathlib, sys

arquivos = [
    "device/samsung_slsi/sepolicy/common/vendor/genfs_contexts",
    "device/samsung_slsi/sepolicy/tee/teegris/vendor/genfs_contexts",
    "hardware/samsung-ext/interfaces/sepolicy/vendor/genfs_contexts",
    "device/samsung/universal7885-common/sepolicy/vendor/genfs_contexts",
    "device/lineage/sepolicy/common/dynamic/genfs_contexts",
    "device/lineage/sepolicy/common/private/genfs_contexts",
    "device/lineage/sepolicy/common/vendor/genfs_contexts",
]
vistos = {}
removidas = 0
for nome in arquivos:
    p = pathlib.Path(nome)
    if not p.is_file():
        continue
    linhas = p.read_text(errors="ignore").splitlines(keepends=True)
    novas = []
    mudou = False
    for linha in linhas:
        t = linha.split()
        if len(t) >= 4 and t[0] == "genfscon":
            chave = (t[1], t[2])
            if chave in vistos:
                if vistos[chave][1] != t[3]:
                    print("ERRO: genfs duplicado com contexto divergente: "
                          "%s %s em %s (%s) vs %s (%s)"
                          % (chave[0], chave[1], vistos[chave][0],
                             vistos[chave][1], nome, t[3]), file=sys.stderr)
                    sys.exit(1)
                print("genfs duplicado removido de %s: %s %s %s "
                      "(ja em %s)" % (nome, t[1], t[2], t[3],
                                      vistos[chave][0]))
                removidas += 1
                mudou = True
                continue
            vistos[chave] = (nome, t[3])
        novas.append(linha)
    if mudou:
        p.write_text("".join(novas))
print("genfs_contexts deduplicados: %d linha(s) removida(s)" % removidas)
# Fail-fast no caso concreto da #30: exatamente 1 entrada, contexto certo.
batt = [v for k, v in vistos.items()
        if k == ("sysfs",
                 "/devices/platform/battery/power_supply/battery/batt_slate_mode")]
if len(batt) != 1 or batt[0][1] != "u:object_r:sysfs_battery_writable:s0":
    print("ERRO: batt_slate_mode ausente ou com contexto inesperado: %s"
          % batt, file=sys.stderr)
    sys.exit(1)
print("batt_slate_mode unico (%s), contexto preservado" % batt[0][0])
PYEOF
# Ferramentas absolutas que o cmd original do generated_kernel_includes
# vai usar (KERNEL_MAKE_CMD/HOSTCC em BoardConfigKernel.mk): conferir
# agora, nao na execucao da regra.
test -x prebuilts/build-tools/linux-x86/bin/make
test -x prebuilts/clang/host/linux-x86/clang-r450784d/bin/clang
echo "BoardConfigLineage incluido; lineageVarsPlugin/KERNEL_* serao exportados pro Soong"
# out/ no segundo disco do runner pra nao encher o disco da source, mas so
# se ele tiver espaco de verdade (>=40 GB livres); senao fica no disco raiz,
# que depois do sync ainda tinha 67 GB livres na run de 2026-12-19.
df -h /mnt 2>/dev/null || true
MNT_FREE_KB="$(df -Pk /mnt 2>/dev/null | awk 'NR==2 {print $4}')"
if [ -n "$MNT_FREE_KB" ] && [ "$MNT_FREE_KB" -ge 41943040 ] && sudo mkdir -p /mnt/out && sudo chown "$USER" /mnt/out 2>/dev/null; then
  ln -sfn /mnt/out out
  echo "out/ -> /mnt/out"
else
  echo "out/ fica no disco raiz (/mnt sem espaco confirmado)"
fi
lunch "rising_a10-${VARIANT}"
prune_repo_objects
# Swap extra de 4 GB (workflow ja cria 4 GB em /mnt/swapfile2; total
# 8 GB extras, swap total ~10 GiB com o de fabrica do runner, igual
# a #31). Na #33 eram 8 GB aqui e o disco estourou: swap maior rouba
# do out/. Em -j2 o pico de RAM e menor que o -j3 que morreu calado
# a 70% na #31. Criado aqui, depois da poda
# (disco livre ~46 GB na #29/#30) e antes do mka,
# que e onde o pico de RAM acontece. No script, nao no workflow: o
# conector do GitHub nao escreve .github/workflows e o Jadson nao
# precisa colar YAML novo pra isso valer no push. Fail-soft: swap e
# mitigacao do -j3, nao requisito provado; se nao criar, avisa e
# segue com o swap existente em vez de matar a run apos o sync.
if grep -q '/mnt/swapfile3' /proc/swaps 2>/dev/null; then
  echo "swap extra /mnt/swapfile3 ja ativo"
elif [ "$(df -Pk . | awk 'NR==2 {print $4}')" -lt 20971520 ]; then
  echo "AVISO: disco livre <20 GB apos poda; swap extra nao criado" >&2
elif sudo fallocate -l 4G /mnt/swapfile3 2>/dev/null \
     || sudo dd if=/dev/zero of=/mnt/swapfile3 bs=1M count=4096 status=none; then
  sudo chmod 600 /mnt/swapfile3
  if sudo mkswap /mnt/swapfile3 >/dev/null && sudo swapon /mnt/swapfile3; then
    echo "swap extra de 4 GB ativo em /mnt/swapfile3 (total extra: 8 GB)"
  else
    echo "AVISO: mkswap/swapon do swap extra falhou; seguindo sem ele" >&2
  fi
else
  echo "AVISO: nao consegui criar /mnt/swapfile3; seguindo sem swap extra" >&2
fi
free -h || true
df -h . || true
echo "mka bacon -j$BUILD_JOBS watchdog ${MKA_TIMEOUT_SECS}s (sync foi -j$SYNC_JOBS; JOBS do workflow=$JOBS ignorado)"
# Watchdog proprio (run #32): mka e funcao do envsetup, `timeout mka`
# nao executa funcao de shell (exit 127 sem compilar nada). Roda em
# background no shell atual (fork preserva funcao/ambiente do lunch)
# e mata o process group inteiro se passar do prazo.

# Poda pos-analise de prebuilts (run #34): source (98G) + out/ +
# ccache nao cabem nos 146G. Cortar prebuilts ANTES da analise ja
# quebrou o Soong repetidas vezes (module types/defaults de
# Android.bp nao compilados), mas DEPOIS que o ninja foi gerado e
# comecou a rodar, arvore sem nenhuma referencia nos .ninja nao e
# entrada de regra nenhuma. O podador roda em background, espera o
# package.ninja (ultimo gerado, depois da analise do Soong e do
# kati) + 180s (passa a checagem de regeneracao do ninja, que
# releria Android.bp apagado), e apaga:
#  - forcados, com evidencia do log da #31 (0 referencias executadas
#    ate 70%; o resto e link/dex/imagens/OTA): remoteexecution-client
#    9.1G (so com RBE ligado), abi-dumps 6.5G (so alvo de checagem
#    de ABI, nao bacon), android-emulator 1.6G (so alvo emulador).
#    Se alguma regra tardia precisar, falha com arquivo faltando,
#    ccache bancado, e a proxima run ressincroniza a source.
#  - genericos prebuilts/*/* e prebuilts/* sem referencia literal
#    nos .ninja (jdk velho, sdk/repo, vndk velho, misc/tools/
#    module_sdk/maven_repo nao usados...), protegendo toolchain que
#    pode ser chamado por caminho implicito (clang, jdk17, sdk
#    current/tools, build-tools, kernel-build-tools, go).
#  NAO podar out/host/linux-x86/bin/go (run #35): os .a dos
#  bootstrap_go_package ali (ex. golang-protobuf-*, fonte em
#  external/golang-protobuf) sao entrada de compilacao/link de
#  ferramentas host (build_license_metadata etc.) durante o ninja
#  principal, nao so do bootstrap. Apagar = "could not import
#  google.golang.org/protobuf/... (file not found)".
# Estimativa: 17-20G liberados no comeco do build, antes do out/
# crescer. frameworks/packages ficam: regras de license metadata e
# copias leem arquivos deles durante o build.
# Run #37 (2026-12-27): a poda fina da #36 apagou cts/test/
# platform_testing INTEIROS forcados e o build morreu a 6%
# (8892/142525) em ~20min: "#include
# <libvts_vintf_test_common/common.h> file not found". O header
# mora em test/vts-testcase/hal/treble/vintf/
# libvts_vintf_test_common/include/ e quem inclui NAO e teste: e
# system/libvintf/AssembleVintf.cpp (libassemblevintf, ferramenta
# host assemble_vintf usada no build pra gerar manifest VINTF).
# Ou seja, test/ tem header/lib consumidos pelo bacon via -I e
# static_libs, mesmo sem nenhum teste compilar; o log da #31 so
# mostrar parse de Android.mk nao provava ausencia de uso. O -I
# aparece literal nos .ninja, entao a correcao e tratar
# cts/test/platform_testing como external: nada forcado, poda so
# de filho direto (cts/*, test/*, platform_testing/*) sem
# referencia literal nos .ninja. Filho direto e o limite seguro:
# candidato ancestral de qualquer referencia (-I, src, license)
# casa por prefixo e fica; podar mais fundo apagaria header
# dentro de um -I referenciado. Ganho quase todo mantido: cts
# 1.7G + test 358M, e so os filhos referenciados ficam.
# Run #38 (2026-12-28): 81% e guarda de disco parou (recorde;
# #31 tinha 70%). Sem log ainda, so o relato. Contas conhecidas:
# pos-poda na #37 eram 53G livres (prebuilts retidos 29G: rust
# 6.5, sdk 3.6, gradle-plugin 3.5, clang 3.5, jdk 2.9, misc 2.6,
# module_sdk 1.5, tools 1.3; external 11G quase nada podado);
# a #38 consumiu ~46G ate a guarda (<6G) faltando 19% +
# empacotamento (pico nunca visto). Pacote conservador, sem
# arvore inteira nem forcado novo: (1) symbols mais cedo
# (20G/2min/60s); (2) ccache teto 4G->3G com cleanup (~1G);
# (3) poda filho-direto-sem-referencia estendida pras outras
# arvores de source + prebuilts profundidade 5 (estimativa
# conjunta 1.5-6G, nao medido); (4) mv do zip na coleta.
# Swap NAO cortado: na #37 o swap usado bateu 7Gi durante a
# analise do Soong (total 10Gi); cortar o extra do script
# arrisca OOM/thrashing na analise e no link/dex final, cujo
# pico de RAM ainda nao foi visto. Estimativa total do pacote:
# ~3-10G na margem. Se nao bastar, o log da #38 (du da parada:
# out/*, product/*, symbols, intermediates) e o que decide o
# proximo corte com evidencia.
# --- BEGIN prune ---
prune_protected() {
  case "$1" in
    prebuilts/clang|prebuilts/clang/*|prebuilts/build-tools|\
    prebuilts/build-tools/*|prebuilts/kernel-build-tools|\
    prebuilts/kernel-build-tools/*|prebuilts/go|prebuilts/go/*|\
    prebuilts/rust|prebuilts/rust/*|prebuilts/jdk|prebuilts/jdk/*|\
    prebuilts/gcc|prebuilts/gcc/*|prebuilts/ndk|prebuilts/ndk/*|\
    prebuilts/sdk/current|prebuilts/sdk/current/*|\
    prebuilts/sdk/tools|prebuilts/sdk/tools/*)
      return 0 ;;
  esac
  return 1
}
prune_unused_prebuilts() {
  local waited=0
  while [ ! -f out/build-rising_a10-package.ninja ] && [ "$waited" -lt 3600 ]; do
    sleep 10; waited=$((waited + 10))
  done
  if [ ! -f out/build-rising_a10-package.ninja ]; then
    echo "poda pos-analise: package.ninja nao apareceu; nao podando" >&2
    return 0
  fi
  sleep "${PRUNE_AFTER_NINJA_DELAY_SECS:-180}"
  local ninja_files=() f cand
  for f in out/soong/build.ninja out/build-*.ninja; do
    [ -f "$f" ] && ninja_files+=("$f")
  done
  [ "${#ninja_files[@]}" -gt 0 ] || return 0
  # Referencias extraidas uma vez: grep por candidato nos .ninja
  # (centenas de MB) competiria com o build em -j2.
  local refs_file
  refs_file="$(mktemp)"
  grep -hoE '(prebuilts|external|cts|test|platform_testing|frameworks|packages|system|hardware|vendor|device|art|bionic|libcore|toolchain|build|kernel)/[^[:space:]]+' "${ninja_files[@]}" \
    2>/dev/null | sort -u > "$refs_file" || true
  if [ ! -s "$refs_file" ]; then
    echo "poda pos-analise: nenhuma referencia extraida; nao podando" >&2
    rm -f "$refs_file"
    return 0
  fi
  echo "== poda pos-analise de prebuilts sem uso no bacon =="
  df -h . || true
  du -sh prebuilts/*/* external/* 2>/dev/null | sort -rh | head -30 || true
  du -sh frameworks packages system hardware vendor device art bionic \
    libcore toolchain build kernel 2>/dev/null || true
  # cts/test/platform_testing NAO sao forcados (run #37): test/
  # tem header/lib usados pelo bacon (libvts_vintf_test_common).
  for cand in prebuilts/remoteexecution-client prebuilts/abi-dumps \
              prebuilts/android-emulator; do
    if [ -d "$cand" ]; then
      echo "podando $cand ($(du -sh "$cand" 2>/dev/null | awk '{print $1}')) forcado pos-analise"
      rm -rf "$cand"
    fi
  done
  # Profundidade maior primeiro: referencia a arquivo dentro da
  # arvore mantem os ancestrais (prefixo literal), mas irmaos sem
  # referencia saem (gradle-plugin/maven_repo/misc/module_sdk...).
  # Toolchain com caminho implicito fica protegido inteiro
  # (prune_protected); external so em profundidade 2 (projeto
  # inteiro sem referencia; subdir pode ser header via -I do pai).
  local depth
  for depth in 5 4 3 2 1; do
    for cand in $(printf 'prebuilts'; printf '/*%.0s' $(seq 1 "$depth")); do
      [ -d "$cand" ] || continue
      prune_protected "$cand" && continue
      if grep -Fq -- "$cand" "$refs_file" 2>/dev/null; then
        continue
      fi
      echo "podando $cand ($(du -sh "$cand" 2>/dev/null | awk '{print $1}')) sem referencia nos .ninja"
      rm -rf "$cand"
    done
  done
  # external e cts/test/platform_testing so em filho direto:
  # subdir pode ser header alcancado via -I do pai (run #37:
  # test/vts-testcase/.../libvts_vintf_test_common/include).
  # Run #38 (81%, recorde, guarda de disco parou): mesmo crivo
  # filho-direto-sem-referencia estendido pras outras arvores de
  # source (frameworks/packages/system/hardware/vendor/device/
  # art/bionic/libcore/toolchain/build/kernel). Filho referenciado
  # fica inteiro (ancestral de referencia casa por prefixo); so sai
  # filho sem nenhuma referencia literal nos .ninja, ex. app nao
  # incluido no produto, HAL de outro aparelho, device de outro
  # modelo. Nada de arvore inteira nem forcado novo. Ganho nao
  # medido (packages 2.2G + frameworks 1.6G + vendor 0.77G pos-sync
  # na #37, resto sem du no log): estimativa 1-4G. Risco e o de
  # sempre: leitura por caminho implicito fora dos .ninja falha
  # com arquivo faltando, ccache bancado, proxima run ressincroniza.
  for cand in external/* cts/* test/* platform_testing/* \
              frameworks/* packages/* system/* hardware/* vendor/* \
              device/* art/* bionic/* libcore/* toolchain/* build/* \
              kernel/*; do
    [ -d "$cand" ] || continue
    if grep -Fq -- "$cand" "$refs_file" 2>/dev/null; then
      continue
    fi
    echo "podando $cand ($(du -sh "$cand" 2>/dev/null | awk '{print $1}')) sem referencia nos .ninja"
    rm -rf "$cand"
  done
  echo "== disco depois da poda pos-analise =="
  df -h . || true
  du -sh prebuilts external cts test platform_testing frameworks \
    packages system hardware vendor device art bionic libcore \
    toolchain build kernel 2>/dev/null || true
  du -sh prebuilts/* 2>/dev/null | sort -rh | head -15 || true
  rm -f "$refs_file"
  # symbols/: copias unstripped pra debug/tombstone, nao entram no
  # zip do bacon nem no target-files. So apaga sob pressao de disco
  # e arquivo com >2min (strip em andamento nao e tocado: arquivo
  # sendo escrito tem mtime atual); ninja nao recheca saida apagada
  # no meio da run. Run #38: limiar 12G->20G, idade 10->2min,
  # intervalo 120->60s. Na fase final de link muitos symbols nascem
  # em minutos; com >10min eles ficavam retidos justamente quando o
  # disco aperta, e a guarda (6G) parava a run com symbols novos
  # ainda ocupando espaco. Comecar aos 20G tambem espalha o IO.
  while true; do
    sleep "${SYMBOLS_PRUNE_INTERVAL_SECS:-60}"
    local free_kb
    free_kb="$(df -Pk . 2>/dev/null | awk 'NR==2 {print $4}')"
    if [ -n "$free_kb" ] && [ "$free_kb" -lt 20971520 ] \
       && [ -d out/target/product/a10/symbols ]; then
      echo "poda symbols sob pressao: livre ${free_kb}KB; symbols=$(du -sh out/target/product/a10/symbols 2>/dev/null | awk '{print $1}')"
      find out/target/product/a10/symbols -type f -mmin +2 -delete 2>/dev/null || true
      find out/target/product/a10/symbols -depth -type d -empty -delete 2>/dev/null || true
      df -h . || true
    fi
  done
}
# --- END prune ---

# --- BEGIN watchdog ---
_pid_alive() {
  # kill -0 sozinho nao basta: filho terminado vira zumbi ate o wait
  # e kill -0 em zumbi retorna sucesso (watchdog esperaria o prazo
  # inteiro a toa apos o mka terminar). Estado Z em /proc = morto,
  # so falta colher o rc com wait.
  [ -d "/proc/$1" ] || return 1
  local state
  state="$(sed 's/.*) //' "/proc/$1/stat" 2>/dev/null | awk '{print $1}')"
  [ -n "$state" ] && [ "$state" != "Z" ]
}
run_mka_watchdog() {
  local timeout_secs="$1"; shift
  local grace_secs="${MKA_WATCHDOG_GRACE_SECS:-60}"
  local disk_min_kb="${MKA_DISK_MIN_KB:-6291456}"
  # set -m: job em background ganha process group proprio, pra matar
  # a arvore (soong/ninja/clang) sem matar este script. stdin de
  # /dev/null: grupo em background lendo terminal levaria SIGTTIN
  # (no runner nao ha tty, mas nao custa).
  set -m
  "$@" < /dev/null &
  local pid=$!
  local start=$SECONDS
  local last_log=$SECONDS
  while _pid_alive "$pid"; do
    local elapsed=$((SECONDS - start))
    local free_kb
    free_kb="$(df -Pk . 2>/dev/null | awk 'NR==2 {print $4}')"
    if [ -n "$free_kb" ] && [ "$free_kb" -lt "$disk_min_kb" ]; then
      echo "WATCHDOG DISCO: livre ${free_kb}KB < ${disk_min_kb}KB; TERM no grupo $pid" >&2
      kill -TERM -- "-$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null || true
      local grace_start=$SECONDS
      while _pid_alive "$pid" && [ $((SECONDS - grace_start)) -lt "$grace_secs" ]; do
        sleep 1
      done
      if _pid_alive "$pid"; then
        kill -KILL -- "-$pid" 2>/dev/null || kill -KILL "$pid" 2>/dev/null || true
      fi
      wait "$pid" 2>/dev/null
      set +m
      return 125
    fi
    if [ "$elapsed" -ge "$timeout_secs" ]; then
      echo "WATCHDOG: mka passou de ${timeout_secs}s; TERM no grupo $pid" >&2
      kill -TERM -- "-$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null || true
      local grace_start=$SECONDS
      while _pid_alive "$pid" && [ $((SECONDS - grace_start)) -lt "$grace_secs" ]; do
        sleep 1
      done
      if _pid_alive "$pid"; then
        echo "WATCHDOG: nao morreu no TERM; KILL no grupo $pid" >&2
        kill -KILL -- "-$pid" 2>/dev/null || kill -KILL "$pid" 2>/dev/null || true
      fi
      wait "$pid" 2>/dev/null
      set +m
      return 124
    fi
    if [ $((SECONDS - last_log)) -ge 600 ]; then
      last_log=$SECONDS
      echo "watchdog: ${elapsed}s de mka; $(df -Pk . 2>/dev/null | awk 'NR==2 {printf "livre %.1fG", $4/1048576}'); $(free -m | awk 'NR==2 {printf "RAM livre %dMi", $7} NR==3 {printf ", swap usado %dMi", $3}')"
    fi
    local remaining=$((timeout_secs - elapsed))
    if [ "$remaining" -gt 5 ]; then sleep 5; else sleep 1; fi
  done
  wait "$pid"
  local rc=$?
  set +m
  return "$rc"
}
# --- END watchdog ---
prune_unused_prebuilts &
PRUNER_PID=$!
set +e
run_mka_watchdog "$MKA_TIMEOUT_SECS" mka bacon -j"$BUILD_JOBS"
MKA_RC=$?
set -e
kill "$PRUNER_PID" 2>/dev/null || true
wait "$PRUNER_PID" 2>/dev/null || true
ccache -s 2>/dev/null | head -20 || true
if [ "$MKA_RC" -eq 124 ]; then
  echo "WATCHDOG: mka passou de ${MKA_TIMEOUT_SECS}s sem fechar; falhando" >&2
  echo "controlado antes do teto de 6h pra salvar ccache e log." >&2
  echo "Proxima run reaproveita o cache e compila so o resto." >&2
  exit 124
elif [ "$MKA_RC" -eq 125 ]; then
  echo "WATCHDOG DISCO: disco quase cheio; falhando controlado pra" >&2
  echo "salvar ccache e log antes do runner morrer sem espaco." >&2
  df -h . || true
  du -sh out "$CCACHE_DIR" prebuilts .repo 2>/dev/null || true
  du -sh out/* out/target/product/a10/* prebuilts/* 2>/dev/null | sort -rh | head -25 || true
  du -sh out/soong/.intermediates out/host out/target/product/a10/obj \
    out/target/product/a10/symbols external frameworks packages \
    system hardware vendor device art kernel 2>/dev/null || true
  exit 125
elif [ "$MKA_RC" -ne 0 ]; then
  echo "mka falhou com codigo $MKA_RC (ccache bancado pra proxima run)" >&2
  exit "$MKA_RC"
fi
set -u

# --- coleta ----------------------------------------------------------------
OUT="out/target/product/a10"
ls -lh "$OUT"/*.zip
# mv, nao cp: mesmo disco, e com o disco no limite duplicar o zip
# (~1.5-2G) na coleta pode falhar depois do build ter fechado.
mv "$OUT"/*.zip "$ARTIFACTS/"
( cd "$ARTIFACTS" && md5sum ./*.zip > md5sums.txt && cat md5sums.txt )
command -v ccache >/dev/null 2>&1 && ccache -s || true
echo "BUILD OK: zip em $ARTIFACTS"
