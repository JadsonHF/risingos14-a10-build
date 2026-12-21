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
BUILD_JOBS=2
ARTIFACTS="${ARTIFACTS:-$KIT_DIR/artifacts}"
MANIFEST_URL="https://github.com/RisingOS-XTI/android"
MANIFEST_BRANCH="thirteen"

mkdir -p "$WORKDIR" "$ARTIFACTS"
cd "$WORKDIR"

# Libera disco extra do runner (toolcaches que nao usamos)
sudo rm -rf /opt/hostedtoolcache /usr/local/share/powershell /usr/share/swift /usr/local/.ghcup /opt/az /opt/google/chrome /opt/microsoft /usr/lib/jvm /usr/share/gradle /usr/local/julia* /usr/share/miniconda /home/runner/.rustup /home/runner/.cargo /usr/local/lib/node_modules 2>/dev/null || true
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
sync_tree() {
  repo sync -q -c --no-clone-bundle --optimized-fetch --prune --force-sync \
    --no-tags -j"$JOBS"
}
sync_tree || { echo "sync falhou, tentando de novo em 30s"; sleep 30; sync_tree; }

echo "== disco depois do sync =="
df -h . || true
du -sh .repo 2>/dev/null || true

# Fase 2: apaga peso pos-sync que o bacon nao usa
# prebuilts/sdk/tools e abi-dumps sao usados na analise do Soong, manter
df -h . || true

# Clang padrao da source e r450784d (soong cc/config); outras versoes pesam GBs
find prebuilts/clang/host/linux-x86 -maxdepth 1 -type d -name 'clang-r*' ! -name 'clang-r450784d' -exec rm -rf {} + 2>/dev/null || true
df -h . || true

# Libera o historico git do .repo antes de compilar (so no CI: depois disso
# nao da pra re-sincronizar sem baixar tudo de novo).
if [ "${PRUNE_REPO:-0}" = "1" ]; then
  # .repo mantido: kernel build usa repo rev-parse
  df -h . || true
fi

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
export USE_CCACHE=0
export CCACHE_DISABLE=1
export CCACHE_EXEC="${CCACHE_EXEC:-/usr/bin/ccache}"
export CCACHE_DIR="${CCACHE_DIR:-$HOME/.ccache}"
if command -v ccache >/dev/null 2>&1; then
  ccache -M 2G || true
  ccache -z || true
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
echo "mka bacon -j$BUILD_JOBS (JOBS do workflow=$JOBS vale so pro sync)"
mka bacon -j"$BUILD_JOBS"
set -u

# --- coleta ----------------------------------------------------------------
OUT="out/target/product/a10"
ls -lh "$OUT"/*.zip
cp "$OUT"/*.zip "$ARTIFACTS/"
( cd "$ARTIFACTS" && md5sum ./*.zip > md5sums.txt && cat md5sums.txt )
command -v ccache >/dev/null 2>&1 && ccache -s || true
echo "BUILD OK: zip em $ARTIFACTS"
