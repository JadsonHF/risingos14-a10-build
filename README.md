# RisingOS 1.4 Elysium (Android 13) — Galaxy A10 (SM-A105M)

Kit de build da ROM completa RisingOS 1.4 com kernel Eureka, preparado em
2026-12-18 a pedido do Jadson. **Nada foi publicado.** O Jadson autorizou:
"Se precisar faz repositório faz privado" — se for pro GitHub, é repo
**privado**, nunca público. A criação do repo fica com o agente principal,
pra confirmar conta/acesso.

Não há garantia de que compila de primeira: é source de 2023 remontada de
mirror. O primeiro build é que revela os erros reais.

## Estado resumido

- A branch `thirteen` da RisingOS **não existe mais** na org atual
  RisingTechOSS (só `fourteen`). Verificado com `git ls-remote` em
  2026-12-18.
- Mas existe mirror completo: **RisingOS-XTI** tem o manifesto `thirteen` e
  todos os ~53 repos de componente da RisingOS em `thirteen` (verificados um
  a um com `git ls-remote`).
- O `vendor/lineage` (android_vendor_rising) do mirror foi bumpado pra
  1.6 Hayabusa em 2025; o kit pina o último commit 1.4 Elysium FINAL
  (`41a80614607092b90aabe30c9ac1bdc3bbadce72`, 2023-11-04).
- Device tree, vendor proprietário e kernel Eureka Android 13 existem e as
  branches conferem. As dependências são exatamente as do
  `eureka_deps.xml` oficial da Eureka pra Android 13.
- Lunch: **`rising_a10-userdebug`** (produto manual em `patches/a10/`,
  porque o gerador da Eureka procura `vendor/rising/config/rising.mk` e na
  1.4 o vendor mora em `vendor/lineage`).

## Fontes verificadas (2026-12-18)

### RisingOS 1.4

- Manifesto original: `https://github.com/RisingTechOSS/android`
  branch `thirteen` — **apagada** (só `fourteen`,
  `5b8deb32004309cb907ef6864c124c4994169af8`). Builds GSI da época
  (MisterZtr/RisingOS_gsi, realahnet/treble_rising) confirmam que o init era
  `repo init -u https://github.com/RisingTechOSS/android -b thirteen`.
- Mirror usado: `https://github.com/RisingOS-XTI/android` branch `thirteen`
  (`63f1878fa8078710912b42f22ebea01a4cfed295`). O `default.xml` é base
  LineageOS 20 (Android 13, AOSP `android-13.0.0_r75`) + snippets
  lineage/pixel/external/rising.
- `snippets/rising.xml` aponta os componentes pra `RisingTechOSS/*`
  `thirteen` (mortos); o local manifest remapeia todos pra
  `RisingOS-XTI/*` `thirteen`, que existem (build/soong, frameworks/base,
  Settings, Launcher3, system/sepolicy, vendor/addons,
  vendor/rising-prebuilts etc. — lista completa no XML).
- Vendor: `https://github.com/RisingOS-XTI/android_vendor_rising`
  branch `thirteen`; `config/version.mk` no commit pinado diz
  `RISING_VERSION := 1.4`, `RISING_CODENAME := Elysium`, `FINAL`.
  Na 1.4 ele é montado em **`vendor/lineage`** e o
  `config/common.mk` inclui `config/rising.mk` + `config/version.mk`.
- `vendor/gms` original (gitlab `minaripenguin/android_vendor_gms`,
  `tm-qpr3`) não responde publicamente → removido; build **vanilla**,
  `WITH_GMS=false`, `TARGET_USES_MINI_GAPPS=false`.
- Projetos QCOM/Pixel-extra do manifesto: removidos/excluídos por grupo
  (`-qcom,-pixel-extra`), não servem pro Exynos e pesam no runner.
  WebView prebuilt mantido só arm64.

### Eureka exynos7885 (device + vendor + kernel)

Amarração oficial Android 13: `eurekadevelopment/local_manifests` aponta pra
`Roynas-Android-Playground/local_manifests` branch `Exynos7885-thirteen`,
arquivo `eureka_deps.xml`. O kit copia essa amarração:

- Device tree: `https://github.com/eurekadevelopment/android_device_samsung_exynos7885`
  branch `android-13` (`13f8c7229cb800b319639db9be534796010d2214`, repo
  arquivado). Contém `a10/`, `a10dd/`, `a20/`, `universal7885-common/`.
  `a10/BoardConfig.mk`: `TARGET_KERNEL_CONFIG := exynos7885-a10_defconfig`,
  system 3.31 GB, vendor 394264576 bytes, assert `a10,a10dd`.
  `a10/full_a10.mk`: core_64_bit + full_base_telephony, modelo SM-A105F
  (o produto do kit ajusta pra SM-A105M).
- Vendor proprietário: `https://github.com/eurekadevelopment/android_vendor_samsung_exynos7885`
  branch `android-13` (`59ac7f279436bd0271c892981e6d9761cb14c8e3`), montado em
  `vendor/samsung` (blobs em `a10/proprietary`).
- Kernel: `https://github.com/eurekadevelopment/Eureka-Kernel-Exynos7885-Q-R-S`
  branch `R15_rom` (`ae00ffd369ac03d49879c0a0c57f20b050552823`), montado em
  `kernel/samsung/exynos7885` (é o `TARGET_KERNEL_SOURCE` do
  BoardConfigCommon), com `arch/arm64/configs/exynos7885-a10_defconfig`.
  Build inline com o clang prebuilt da árvore (r416183b via snippet lineage).
- Dependências de hardware/sepolicy do `eureka_deps.xml` (todas verificadas
  existentes): `hardware/samsung_slsi/libbt`, `scsc_wifibt/wifi_hal`,
  `scsc_wifibt/wpa_supplicant_lib` (LineageOS `lineage-20`);
  `device/samsung_slsi/sepolicy` e `hardware/samsung-ext/interfaces`
  (Roynas `lineage-20`); `hardware/samsung` (Roynas `thirteen`);
  `hardware/samsung_slsi-linaro/{graphics,exynos,config,openmax}`
  (Eureka `lineage-19.1`). São exatamente os includes do
  `universal7885-common/BoardConfigCommon.mk`
  (`hardware/samsung_slsi-linaro/config/BoardConfig7885.mk`,
  `device/samsung_slsi/sepolicy/sepolicy.mk`,
  `hardware/samsung-ext/interfaces/sepolicy/SEPolicy.mk`).
- Precedente: crDroid 9 (Android 13) pra A20/A20e e DerpFest 13 pro A10
  usaram essa mesma combinação device `android-13` + kernel `R15_rom` +
  vendor `android-13`. RisingOS 1.1 Babylon já saiu pro A10 pela Eureka
  (maio/2023, kernel EK-R11.5); a 1.4 nunca saiu pra ele.

## Arquivos do kit

- `local_manifests/risingos14-a10.xml` — remapeia RisingTechOSS→RisingOS-XTI,
  remove QCOM/GMS/WebView x86, pina o vendor 1.4 e adiciona as deps Eureka.
- `patches/a10/rising_a10.mk` + `patches/a10/AndroidProducts.mk` — produto
  `rising_a10` vanilla, sem blur/Face Unlock (2 GB de RAM), bootanimation 720.
- `scripts/build.sh` — repo init (shallow, sem qcom/pixel-extra), sync com
  retentativa, aplica o produto, confere versão 1.4 e defconfig, ccache,
  `lunch rising_a10-userdebug`, `mka bacon -j4`, coleta zip + md5.
- `.github/workflows/build.yml` — runner `ubuntu-22.04`, timeout 360 min,
  libera disco, swap 8 GB, deps A13, cache de ccache, sobe zip e log como
  artifact (14 dias). Só roda manual (`workflow_dispatch`).

## Riscos concretos

1. **Mirror não-oficial**: RisingOS-XTI é backup de terceiros. Os repos
   existem e o vendor confere 1.4, mas ninguém garante que cada componente
   está byte a byte igual ao original de 2023, nem que vai continuar no ar.
2. **Sync**: ~centenas de projetos de 2023 (LineageOS 20, AOSP r75, forks
   minaripenguin, faceunlock no GitLab). Qualquer repo apagado/renomeado
   quebra o sync; só o primeiro sync mostra quais.
3. **Disco/RAM do runner**: source A13 + out + ccache é apertado. Mitigações
   no kit: shallow clone, sem qcom/pixel-extra/gms, WebView só arm64,
   limpeza de disco, `PRUNE_REPO=1` apaga o histórico `.repo` pós-sync,
   ccache limitado a 5 GB (era 15 GB; a run de 2026-12-18 morreu com
   "No space left on device", então a correção liberou mais disco do runner,
   deixou o sync mais silencioso e baixou o ccache pra 5 GB — run nova
   necessária, reexecutar a antiga reaproveita o código sem a correção),
   `-j4`, swap 8 GB. Mesmo assim pode estourar.
4. **Repo privado consome minutos de Actions** do plano gratuito; um build
   de até 6 h pode comer boa parte da cota mensal. Público seria grátis,
   mas o Jadson mandou privado — fica privado.
5. **Compatibilidade device × RisingOS 1.4**: a device tree `android-13`
   foi feita pra ROMs base Lineage/crDroid A13 e o gerador dela até conhece
   Rising, mas nunca foi buildada contra a 1.4 Elysium. Esperar atrito em:
   SELinux/sepolicy (tipos duplicados com o `system/sepolicy` da Rising),
   VNDK/HALs antigos (blobs Samsung era Android 11, `VENDOR_SECURITY_PATCH
   2021-12-01`), VINTF manifest, câmera/áudio/RIL, e pacotes que a Rising
   espera (SystemUIGoogle, SettingsGoogle, WallpaperPickerGoogleReleasePrebuilt
   vêm de vendor/pixel-framework e rising-prebuilts do mirror).
6. **Kernel 4.4 inline** com clang da árvore: a Eureka buildava assim nas
   ROMs A13 dela, mas qualquer flag nova do build/make da Rising pode
   quebrar. Fallback (não aplicado): boot prebuilt do Eureka R15/BakaSU já
   compilado — só se o Jadson aprovar trocar o inline.
7. **Tamanho das imagens**: system tem teto de 3.31 GB e vendor de
   ~376 MB na partição do A10; Rising vanilla pode passar do system e o
   build só avisa no fim (ou o flash aborta). Aí seria cortar apps pesados
   (Backgrounds, DesktopMode, ParallelSpace, GameSpace) numa segunda rodada.
8. **Boot**: compilar ≠ bootar. Fingerprint do produto é o stock A11
   (sem spoof cheetah), Play Integrity tende a continuar sem passar, e
   TikTok/Minecraft/Muse só testando no aparelho, com backup do boot antes.

## O que só o primeiro build revela

- Se todos os projetos do manifesto ainda sincronizam.
- Erros de Soong/make da combinação Rising 1.4 × device tree Eureka.
- Conflitos de sepolicy e VINTF.
- Se o kernel R15_rom compila inline nessa árvore.
- Se system/vendor cabem nas partições do A10.
- Se o zip gerado instala e boota (logcat da primeira subida).

## Próximos passos

1. Agente principal cria o repo **privado** na conta do Jadson
   (nome sugerido: `risingos14-a10-build`), sobe este kit e confirma acesso.
2. Rodar o workflow manualmente (`workflow_dispatch`, variant `userdebug`).
3. Se falhar: baixar o artifact `build-log`, corrigir o erro concreto
   (sync → patch no local manifest; compile → patch em `patches/`), repetir.
   Cada rodada é um erro a menos; ROM remontada raramente passa de primeira.
4. Se gerar zip: conferir md5, backup do boot no TWRP, flash, testar
   TikTok normal/Lite, Minecraft, troca de apps e Muse — os testes do Jadson.

## Corte de disco (2026-12-18, apos 2x "No space left on device")

- Manifesto: removidos cts, test/*, platform_testing, developers, tools/test e
  prebuilts nao usados no bacon (android-emulator, qemu-kernel, ndk, gcc host
  glibc+mingw, jdk8/9, clang-tools, vndk v28/v29, etc). Kernel Eureka usa
  clang/lld, nao gcc. Mantidos clang, sdk, abi-dumps, webview arm64,
  Backgrounds e rising-prebuilts (podem ser PRODUCT_PACKAGES).
- repo init: --no-use-superproject --partial-clone --clone-filter=blob:none,
  grupos -cts,-vts alem dos anteriores.
- build.sh: libera mais toolcaches do runner (chrome, jvm, gradle, rustup...)
  e apaga versoes de clang != r450784d apos o sync.
- Estimativa: ~15-25 GB a menos no sync (testes/prebuilts em dobro: .repo +
  working tree) + alguns GB de toolcache/clang. Nao garantido; se encher de
  novo, proximo passo e editar o workflow (swap 8G->4G) ou maximize-build-space.

## Fase 2 disco (2026-12-19, apos 3a falha "No space left")

- Workflow: easimon/maximize-build-space junta / + /mnt num volume so
  (~120 GB uteis), remove dotnet/android/haskell/codeql/docker; WORKDIR e
  ARTIFACTS em /mnt/build; swap 8G->4G; cache de ccache removido e
  USE_CCACHE=0 na primeira build (cache restaurado ocupava GBs).
- Source: fora Backgrounds, DesktopMode, GameSpace, ParallelSpace, OmniJaws,
  VncFlinger/tigervnc, hardware/google/*, vendor/rising-prebuilts e
  vendor/pixel-framework. Verificado no vendor 1.4 pinado: eram
  PRODUCT_PACKAGES em config/rising.mk e inherit em config/common.mk;
  build.sh remove via sed (substituicao, preserva continuacoes do make) e
  adiciona WallpaperPicker2 no lugar do prebuilt do Google.
  Risco: Settings/SystemUI da Rising podem referenciar SystemUIGoogle/
  SettingsGoogle; se o Soong reclamar, volta pixel-framework.
- Pos-sync: apaga prebuilts/abi-dumps, sdk/tools, sdk/repo, clang != r450784d
  e o .repo (ja existia). WebView arm64 mantido (ROM precisa).
- Economia estimada: +30-50 GB uteis do volume unificado, ~1-2 GB de source,
  4 GB de swap, sem ccache. Se ainda nao couber: runner maior e pago
  (minutos cobrados, nao recomendado sem custo claro) ou build em 2 jobs
  com cache da source sincronizada (cache de Actions tem teto de 10 GB/repo,
  nao comporta a source; artifact tambem nao). Alternativa real seria
  compilar fora do GitHub (maquina com 16 GB RAM e 200 GB disco).

## Apps restaurados (2026-12-19, pedido do Jadson)

Com o repo publico durante o build (runner grande, 67 GB livres apos o
sync), os apps/extras cortados na fase 2 voltaram: Backgrounds,
DesktopMode, GameSpace, ParallelSpace, OmniJaws, Updater,
VncFlinger/tigervnc, vendor/rising-prebuilts, vendor/pixel-framework,
hardware/google/camera e pixel-sepolicy (pixel ja tinha voltado pelo
powerstats). Os sed que tiravam os PRODUCT_PACKAGES Google/Pixel e o
inherit do VncFlinger sairam do build.sh. Repos somam ~167 MB, impacto
de disco desprezivel. Cortes pesados de prebuilts (emulator/ndk/jdk/
gcc/qemu/vndk antigos) e a correcao csuite/cts/vts continuam.

## Auditoria run #26 (2026-12-25, log de 2026-12-21)

Run #26 (commit ec55e77): sync falhou com HTTP 429 no checkout de
`prebuilts/maven_repo/android` (fetch promisor do partial-clone, sync
-j4); a retentativa apos 30s passou. Disco pos-sync: so 23G livres de
146G (`.repo` = 26G). Build morreu no bootstrap do Soong: travado
~6 min em `test android/soong/apex`, runner recebeu shutdown signal,
exit 143, sem zip/log artifact. Causa do shutdown nao provada (host
matou o runner; disco apertado e RAM sao suspeitos, nao fato).

Por que 23G e nao os 67G de 2026-12-19: (a) cts/vts/test e os
prebuilts pesados (emulator/ndk/jdk/gcc/qemu/vndk/mlts) foram
restaurados em 2026-12-19 apos quebrarem a analise do Soong quando
removidos (csuite_test, vndk v28/v29, libwinpthread, sdk/tools);
(b) a poda do `.repo` foi desligada porque apagar tudo quebrava o
rev-parse do kernel. Apps restaurados somam so ~167 MB, nao sao eles.

Correcoes preparadas em `scripts/build.sh` (sem push, sem run,
aguardando aprovacao do Jadson; workflow e manifesto intactos, nao
precisa colar YAML novo):

1. Sync resiliente a 429: `SYNC_JOBS=2` forcado no script (o
   `JOBS=4` do workflow e ignorado), ate 5 tentativas com backoff
   60/120/240/480s, ultimas em -j1, `--fail-fast` pra retentar logo.
2. Poda pos-lunch de `.repo/project-objects` (o grosso dos 26G),
   preservando os objetos do kernel Eureka, o esqueleto
   `.repo/projects` e manifests; fail-fast com
   `git -C kernel/samsung/exynos7885 rev-parse --verify HEAD^{commit}`
   logo apos podar. Diagnostico `du` pos-sync no log pra proxima
   auditoria nao chutar.
3. `BUILD_JOBS=2` forcado confirmado no log da #26 (`mka bacon -j2`);
   ccache desativado (`USE_CCACHE=0`, `CCACHE_DISABLE=1`) com o
   binario `/usr/bin/ccache` presente e conferido, nunca removido.

Incertezas que continuam: shutdown do runner pode repetir sem relacao
com disco; changelog/versao via `git log` de outros projetos pode
falhar sem os objetos podados; 23G + poda estimada (~20G) pode ainda
ser pouco pro `out/` completo; nada disso prova que compila ou boota.

## Auditoria run #27 (2026-12-25)

Sync retry funcionou (tentativa 1 caiu em erro de rede, tentativa 2
passou) e a poda pos-lunch funcionou (`rev-parse do kernel OK apos
poda`). A run morreu no primeiro compile:
`ccache: error: Failed to create directory /home/runner/.ccache/tmp:
Not a directory`. Causa: `USE_CCACHE=0`/`CCACHE_DISABLE=1` nao tiram
o prefixo `/usr/bin/ccache` do comando gerado pelo Soong (o
vendor/lineage forca o wrapper) e o ccache inicializa o diretorio
antes de honrar o DISABLE; e `$HOME/.ccache` existia como arquivo,
nao diretorio. Correcao em `scripts/build.sh` (sem push, sem run,
aguardando aprovacao): garantir `CCACHE_DIR` como diretorio valido
antes do build — remove se for arquivo, `mkdir -p` incluindo `tmp/`,
fallback pra `$WORKDIR/.ccache` se nao for gravavel, fail-fast
`test -d "$CCACHE_DIR/tmp"`. Sync retry e poda intactos. Incerteza:
o que criou o arquivo `~/.ccache` nao foi identificado (workflow so
exporta a variavel; nao ha actions/cache no workflow atual), mas a
correcao nao depende disso. Nada prova que compila ou boota.

## Auditoria run #28 (2026-12-25)

Progresso real: sync de primeira, ccache ok, poda liberou
`.repo` 26G -> 1.3G (47G livres), analise do Soong passou e a
compilacao passou de 0%. Morreu em 1% (2284/142525) na regra
`build-manifest.xml`: ela roda `repo manifest -o - -r`, que faz
`rev-parse HEAD^{commit}` em TODOS os projetos do manifesto; sem os
`project-objects` podados, `fatal: not a git repository` em
`android_development`. A incerteza da auditoria #26 (changelog/
versao via git em outros projetos) se confirmou, so que fatal e
cedo. Manter so HEAD/refs nao basta: `HEAD^{commit}` exige o objeto
commit presente (testado localmente).

Correcao em `scripts/build.sh` (sem push, sem run, aguardando
aprovacao), combinando (a)+(b) e mantendo o ganho de disco:

1. (a) Antes da poda, gerar `build-manifest.xml` com o comando
   exato da regra no caminho intermediates
   (`out/target/product/a10/obj/ETC/build-manifest_intermediates/`);
   se o ninja considerar a saida atualizada, nem reroda a regra.
   Fail-fast se a geracao falhar ou sair vazia, ainda antes de podar.
2. (b) Podar so packs/objetos soltos de `.repo/project-objects`
   (kernel Eureka intacto), preservando o esqueleto
   (HEAD/config/refs/packed-refs) e reinserindo como objeto solto o
   commit do HEAD de cada projeto (centenas de bytes/projeto), via
   python embutido com `GIT_NO_LAZY_FETCH=1` (nada de fetch promisor
   disparar 429). Assim `HEAD^{commit}` e o proprio
   `repo manifest -r` funcionam mesmo se a regra rerodar.
3. Fail-fast pos-poda: `HEAD^{commit}` de todos os projetos,
   rev-parse do kernel e `repo manifest -r` completo (consumidor
   exato da #28), antes do `mka`.

Opcao (c) descartada: apagar prebuilts grandes pos-sync
(remoteexecution-client 9.1G, rust 6.5G, abi-dumps 6.5G,
gradle-plugin 3.9G) nao tem evidencia de seguranca — cortes de
prebuilts ja quebraram a analise do Soong repetidamente
(csuite_test, vndk v28/v29, sdk/tools, abi-dumps restaurados em
2026-12-19) e rust e toolchain de modulos Rust do Android 13. Nao
precisa: (a)+(b) mantem os ~24.7G liberados pela poda.

Validacao: `bash -n` OK; logica testada em estrutura falsa estilo
repo (project-objects bare + `.repo/projects` com objects symlink,
HEAD detached e em branch, kernel Eureka): manifest pre-gerado,
packs podados so fora do kernel, `HEAD^{commit}` resolve em todos,
`repo manifest -r` pos-poda OK. Shellcheck nao instalado aqui.

Incertezas que continuam: `git log`/changelog de projetos podados
sai vazio ou falha tolerada (na #28 "Generating changelogs" passou
apos a poda, conteudo nao verificado); outro consumidor de
historico completo pode aparecer mais adiante (releasetools/OTA);
47G livres pode ainda ser pouco pro `out/` completo; a coleta de
HEADs roda ~3 chamadas git por projeto (~1200 projetos), deve
levar dezenas de segundos. Nada prova que compila ou boota.

## Auditoria run #29 (2026-12-25)

Progresso grande: compilacao chegou a 52% (75141/142525). Morreu no
`recovery_sepolicy.cil`: checkpolicy `unknown type
hal_lineage_fastcharge_default` em
`device/samsung_slsi/sepolicy/common/vendor/hal_lineage_fastcharge_default.te:3`
(o `set_prop` expandido). Sync retry, ccache e poda com HEAD
funcionaram de novo; nao foram tocados.

Causa, com fonte: o arquivo da Samsung (Roynas
`android_device_samsung_slsi_sepolicy` branch `lineage-20`) e os
irmaos `hal_lineage_{health,powershare,touch}_default.te` so
referenciam os types. A declaracao
(`type hal_lineage_fastcharge_default, domain;` +
`hal_server_domain(...)` + `_exec` + `init_daemon_domain`) vive em
`device/lineage/sepolicy/common/vendor/hal_lineage_fastcharge_default.te`
— LineageOS `android_device_lineage_sepolicy` branch `lineage-20.0`,
e identico no fork `minaripenguin/android_device_lineage_sepolicy`
branch `thirteen`, que o manifesto base ja sincroniza
(`snippets/lineage.xml`, path `device/lineage/sepolicy`). O projeto
esta na arvore; o que falta e o include: no `build/make`
(`core/config.mk:1267-1273`, mirror XTI `thirteen`) o
`device/lineage/sepolicy/common/sepolicy.mk` so e incluido com
`LINEAGE_BUILD` nao-vazio, e o `envsetup.sh` so seta `LINEAGE_BUILD`
pra produto `lineage_*` — o nosso e `rising_a10`. E o mesmo motivo
do include manual do `BoardConfigLineage.mk` (config.mk:360), ja
feito no kit. A Eureka inclui a sepolicy Samsung
(`universal7885-common/BoardConfigCommon.mk:112-113`) presumindo a
da Lineage presente, como nas ROMs base Lineage/crDroid dela.

Correcao em `scripts/build.sh` (sem push, sem run, aguardando
aprovacao), mesmo padrao do BoardConfigLineage: append idempotente
de `include device/lineage/sepolicy/common/sepolicy.mk` no fim do
`device/samsung/a10/BoardConfig.mk` (depois do BoardConfigCommon),
com fail-fast antes do lunch (`test -f` do sepolicy.mk + grep da
declaracao do type). Exportar `LINEAGE_BUILD=a10` foi descartado:
ligaria outros caminhos `lineage_*` do build e duplicaria o
BoardConfigLineage manual. Como
`BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE=ext4`, o
`TARGET_USES_PREBUILT_VENDOR_SEPOLICY` nao vira true e o
`common/sepolicy.mk` adiciona `common/dynamic` + `common/vendor`
ao `BOARD_VENDOR_SEPOLICY_DIRS` (declaracoes) e `common/public` +
`common/private` ao system_ext. O `exynos/sepolicy.mk` ficou fora:
nada referencia `hal_lineage_livedisplay_exynos` nesta arvore e ele
aponta pra `exynos/private`/`exynos/dynamic`, inexistentes no fork
sincronizado. Sem duplicacao esperada: os arquivos de mesmo nome
nas outras arvores (`hal_camera_default.te` etc.) so referenciam,
nao declaram.

Validacao: `bash -n` OK; append testado 2x em estrutura falsa
(idempotente, 1 include). Incertezas: a sepolicy common inteira
entrando pode revelar o proximo unknown type/duplicado mais adiante
(private/public/dynamic nunca compilaram nesta combinacao); 52% nao
prova o resto (kernel, imagens, tamanho do system) nem boot.

## Auditoria run #30 (2026-12-26)

52% de novo (75141/142525), `recovery_sepolicy.cil`, agora checkpolicy
`duplicate entry for genfs entry (sysfs,
/devices/platform/battery/power_supply/battery/batt_slate_mode)`.
Sync de primeira, ccache, poda com HEAD e o include da sepolicy
Lineage funcionaram; o `unknown type` da #29 sumiu.

Causa, corrigindo a hipotese inicial: a duplicata NAO veio da
sepolicy common da Lineage (dynamic/private dela nao tem essa
entrada). E Eureka x SLSI, ambas incluidas pelo
`universal7885-common/BoardConfigCommon.mk` (sepolicy.mk da SLSI +
`sepolicy/vendor` da universal7885-common), contexto identico
`u:object_r:sysfs_battery_writable:s0`:
`device/samsung_slsi/sepolicy/common/vendor/genfs_contexts:27` e
`device/samsung/universal7885-common/sepolicy/vendor/genfs_contexts:4`.
Ja existia antes; na #29 o unknown type parou o checkpolicy antes
da duplicata e mascarou. Varredura de todas as arvores incluidas
(vendor/public/private: SLSI+teegris, samsung-ext, Eureka, Lineage
common, system/sepolicy): unica duplicata de genfs; sem duplicata
entre arvores em file/property/service/vndservice/seapp_contexts,
sem type/attribute/typealias declarado duas vezes. (Uma entrada
identica de hwservice_contexts entre lineage dynamic e vendor, que
o include upstream sempre juntou; contextos nao passam pelo
checkpolicy.)

Correcao em `scripts/build.sh`, generica: deduplicar os
`genfs_contexts` das arvores incluidas antes do lunch, mantendo a
primeira ocorrencia de (fs, path) e removendo so duplicata com
contexto identico (rotulo nao muda; remove a linha do lado Eureka).
Contexto divergente pro mesmo (fs, path) e fail-fast, nao escolha
calada. Fail-fast final: `batt_slate_mode` unico com o contexto
esperado. Idempotente.

Tempo (proposta de 2026-12-26, contas em
`~/workspace/proactivity/risingos-run30-tempo-6h.md`): -j2 fez 52%
em ~3h14 de compilacao, fechar projetava >6h e o job morre em 6h
(timeout 360). `BUILD_JOBS` 2 -> 3 (meio-termo; -j4 morreu calado a
38% nas #23/#24, suspeita de OOM nunca provada) + swap extra de
4 GB criado no script apos a poda, antes do mka (workflow 4 GB +
script 4 GB = 8 GB extras; no script porque o conector nao escreve
`.github/workflows`, entao vale no push sem colar YAML). Swap
fail-soft com aviso, guard de disco livre <15 GB, custa 4 GB dos
~46 GB livres pos-poda.

Validacao: `bash -n` OK; dedup testado em arvore falsa com os
arquivos reais: remove 1 linha (Eureka), 2a vez remove 0
(idempotente), contexto divergente sai com erro. Incertezas: -j3
pode voltar a morte calada por RAM; outro erro de sepolicy/build
pode aparecer depois dos 52% (kernel, imagens, OTA, tamanho do
system); nada prova compilar nem bootar. Push seria so
`scripts/build.sh` + `README.md`, aguardando aprovacao do Jadson;
RUN e dele, sem correcao depois do RUN.

## Auditoria run #31 (2026-12-26): 70%, morte calada e o teto de 6h

Run #31 com o pacote da #30 (dedup genfs + -j3 + swap extra): sync de
primeira, poda ok (46G livres, 42G apos swap), sepolicy passou,
compilacao chegou a 70% (100076/142525) e morreu em
`libwilhelm IAutomaticGainControl.o` sem erro do compilador e sem
"Killed" no log: assinatura de OOM kill do clang, como -j4 a 38% nas
#23/#24. Swap total era 10 GiB no log apos o extra do script, RAM 15Gi,
aviso do proprio
build: minimo ~16GB.

Contas de tempo (UTC do runner): mka comecou 11:49, 40% as 13:54
(2h05), morte 16:06 (4h17 de compilacao). Ritmo caindo de 19%/h pra
13,6%/h; os 30% restantes levariam >=2h12 no ritmo final (link, dex,
imagens e OTA tendem a ser mais lentos por %), compilacao >=6h29 e
job >=6h50 com sync/setup. Ou seja: mesmo sem OOM, -j3 morria no teto
de 6h do job (timeout 360). E -j3 nao rendeu mais que o -j2 da #29
(52% em 3h14, ~16%/h): paralelismo nao e o gargalo que resolve.

Correcao empacotada (script + workflow do kit, sem push):
1. ccache LIGADO (`USE_CCACHE=1`, sem `CCACHE_DISABLE`, teto 9G com
   compressao; limite de cache do GitHub e 10 GB/repo) e persistido
   entre runs via `actions/cache/restore` + `actions/cache/save` com
   `if: always()` no workflow (o combinado so salva em sucesso; run
   que falha precisa bancar o cache). Chave por run_id com
   restore-keys por prefixo: cada run salva novo, restaura o ultimo.
   A 1a run com ccache compila e banca; a 2a reaproveita os objetos e
   so compila o resto, cabendo nas 6h. O workflow o Jadson cola
   manualmente (conector nao escreve `.github/workflows`); arquivo
   pronto em `~/workspace/build-ccache.yml`.
2. `BUILD_JOBS` 3 -> 2: mesmo ritmo observado, menos pico de RAM.
3. Swap extra do script 4 -> 8 GB (total extra 12 GB, swap ~14 GiB),
   guard de disco <20 GB. Risco: thrashing deixa lento.
4. Watchdog no mka: `timeout 18900` (5h15). Se nao fechar, falha
   controlada antes do teto de 6h, dando tempo de salvar ccache e
   subir log; timeout do job cancela tudo e pode perder o cache.

Validacao: `bash -n` OK, YAML parse OK. Incertezas: ccache de 70% da
ROM pode passar de 9G comprimido e sofrer eviction LRU (hit parcial
na 2a run); overhead do ccache frio na 1a run; hit nao elimina
preprocessamento/lookup de 100k acoes; OOM pode voltar mesmo em -j2
na fase de link/dex; nada prova compilar nem bootar. Push seria
`scripts/build.sh` + `README.md` pelo conector e o workflow colado
pelo Jadson; RUN e dele, sem correcao depois do RUN.

## Auditoria run #32 (2026-12-26): watchdog quebrado, nem compilou

Run #32 com o pacote da #31 (ccache persistido + -j2 + swap maior +
watchdog) e o workflow novo colado: sync, poda e swap extra de 8 GB
ok (swap total 14 GiB, 38G livres), mas a compilacao nem comecou:
`timeout: failed to run command 'mka': No such file or directory`,
exit 127, ccache 0.00/9.00 GB. Causa: `mka` e funcao do shell
(`build/envsetup.sh`), nao executavel; o `timeout` do coreutils so
executa binario. O watchdog da #31 nasceu quebrado e a run morreu
em segundos depois do lunch -- pelo menos nao gastou horas nem
bancou cache vazio por cima de nada (nao havia cache ainda).

Correcao em `scripts/build.sh` (sem push): watchdog proprio no
script, sem `timeout` externo. `run_mka_watchdog 18900 mka bacon
-j2` roda o mka em background no shell atual (fork preserva funcao
e ambiente do lunch) com `set -m` pra ganhar process group proprio;
passou de 5h15, TERM no grupo inteiro (soong/ninja/clang), 60s de
graca, KILL no grupo, rc 124 -- mesmo contrato que o codigo abaixo
ja esperava do `timeout -k 60`. Alternativas descartadas: `export
-f mka` + `bash -c` (mka depende de outras funcoes/variaveis do
envsetup) e re-source + lunch num filho (custa minutos e o TERM
cairia so no bash, deixando ninja orfao escrevendo no ccache
durante o save). ccache persistido, `BUILD_JOBS=2` e swap intactos;
workflow nao muda (o YAML colado na #32 continua valendo).

Validacao: `bash -n` OK; watchdog extraido do proprio build.sh e
testado com mka falso (funcao de shell): sucesso propaga rc 0,
falha propaga rc 7, funcao travada com filho `sleep 300` morre no
prazo com rc 124 e sem filho vivo, funcao que ignora TERM morre no
KILL apos a graca. Detalhe pego no teste: `kill -0` em filho zumbi
retorna sucesso, entao "vivo" e checado pelo estado em `/proc`.
Incertezas: comportamento do soong/ninja ao TERM do grupo nao foi
testado de verdade (so no falso); deteccao de fim atrasa ate 5s
(poll), irrelevante em 5h15; a 1a run com ccache de verdade ainda
e a proxima. Push seria so `scripts/build.sh` + `README.md`,
aguardando aprovacao do Jadson; RUN e dele, sem correcao depois
do RUN.

## Auditoria run #33 (2026-12-26): disco cheio com ccache

Primeira run com ccache de verdade (watchdog corrigido da #32):
morreu de disco cheio -- `No space left on device` ate no log do
runner (`Worker_20261226-192248-utc.log`), sem log completo ainda.
Contas dos logs anteriores: runner 146G, 121G livres no inicio;
pos-sync 23G livres (source ~98G: prebuilts 50G, .repo 26G,
external 11G); poda do .repo (26G -> 1.4G) libera pra 46G livres.
Na #31 (sem ccache, swap extra do script 4 GB) o mka comecou com
42G livres e chegou a 70% sem morrer de disco. Na #32/#33 o swap
extra do script subiu pra 8 GB (38G livres no inicio do mka) e o
ccache crescendo ate o teto de 9G espremeu o out/ pra ~29G; out/
alem dos 70% + imagens/empacotamento estouraram. Nao da pra provar
em que % morreu sem o log, mas a soma fecha: 38 - 9 = 29G pro out/
contra 42G na #31.

Correcao de espaco em `scripts/build.sh` (sem push, workflow nao
muda -- o export do script sobrescreve o `CCACHE_MAXSIZE=9G` do env
do workflow):

1. Teto do ccache 9G -> 6G (limite do GitHub e 10 GB/repo; 6G
   ainda banca a maior parte dos objetos, com eviction LRU do
   resto -- hit parcial ja era a incerteza da #31).
2. Swap extra do script 8 -> 4 GB (swap total ~10 GiB, igual a
   #31, mas agora em -j2 com pico de RAM menor que o -j3 que
   morreu calado a 70%). Inicio do mka volta a ~42G livres, e com
   teto de ccache de 6G sobram ~36-39G pro out/: +7-10G de folga
   contra a #33.
3. Watchdog ganha guarda de disco: livre <6G, TERM/KILL no grupo
   e rc 125 controlado, deixando espaco pra salvar ccache e subir
   log em vez de o runner morrer sem log nenhum.
4. `apt-get clean` na limpeza inicial (seguro, provado).
   Prebuilts grandes (remoteexecution-client 9.1G, abi-dumps
   6.5G, rust 6.5G) NAO foram cortados: cortes assim quebraram a
   analise do Soong repetidas vezes (2026-12-19, auditoria #28).

Validacao: `bash -n` OK; watchdog extraido e testado com funcao
falsa: sucesso rc 0, guarda de disco com limiar forcado mata a
funcao travada e retorna rc 125. Incertezas: sem o log da #33 nao
se sabe em que %/fase o disco estourou (pode ter sido no
empacotamento, pico maior que o da compilacao); 36-39G pro out/
pode ainda nao bastar pro pico final com imagens + OTA +
target-files coexistindo; ccache de 6G pode dar hit parcial e
exigir uma 3a run; swap menor pode voltar o OOM no link/dex em
-j2. Nada prova compilar nem bootar. Push seria so
`scripts/build.sh` + `README.md`, aguardando aprovacao do Jadson;
RUN e dele, sem correcao depois do RUN.

## Auditoria run #34 (2026-12-27): guarda de disco funcionou, disco nao

Print da run #34 (pacote da #33: ccache 6G, swap extra 4 GB, guarda
de disco): watchdog parou controlado com rc 125 e 5.1G livres
(146G, 141G usados, 97%), log salvo -- a guarda cumpriu o papel.
O ccache da #33 foi reaproveitado: hits 22.86% (12939/56610),
misses 43671, cache 3.97/6.00G. Mesmo assim encheu em ~54%
(76757/142525).

Contas: inicio do mka com ~38-42G livres (46G pos-poda do .repo,
menos swap extra 4 GB e o ccache restaurado), fim com 5.1G:
out/ + crescimento do ccache consumiram ~33-37G em 54%. Na #31,
sem ccache, 42G chegaram a 70% sem morrer de disco; o ccache
duplica objeto (out/*.o + cache comprimido) e come a folga que o
out/ usava sozinho. Faltam 46% + empacotamento (imagens + OTA +
target-files coexistindo, pico nunca visto): precisa de ~15-25G
a mais do que a #34 tinha. /mnt e o mesmo disco (df /mnt =
/dev/root 146G nos logs), nao ha volume separado pra mover
ccache/out. Apagar intermediates do out/ durante o build foi
descartado: .o pode ser reusado em outro link da mesma run e o
ninja nao recheca saida apagada no meio.

Correcao empacotada em `scripts/build.sh` (sem push, workflow nao
muda):

1. Poda pos-analise de prebuilts (`prune_unused_prebuilts`, em
   background): espera o `out/build-rising_a10-package.ninja`
   (ultimo gerado, depois da analise do Soong e do kati) + 180s
   (passa a checagem de regeneracao do ninja) e apaga arvores sem
   uso no bacon. Cortar prebuilts antes da analise ja quebrou o
   Soong repetidas vezes; depois do ninja gerado, arvore sem
   referencia nos .ninja nao e entrada de regra. Forcados, com
   evidencia do log da #31 (0 referencias executadas ate 70%; o
   resto e link/dex/imagens/OTA): `remoteexecution-client` 9.1G
   (so com RBE), `abi-dumps` 6.5G (so alvo de checagem de ABI),
   `android-emulator` 1.6G (so alvo emulador) e os .a do
   bootstrap Go em `out/host/linux-x86/bin/go`. Genericos
   `prebuilts/*/*` e `prebuilts/*` sem referencia literal nos
   .ninja (jdk velho, sdk/repo, vndk velho, misc/tools/module_sdk/
   maven_repo nao usados), protegendo clang, jdk17, sdk
   current/tools, build-tools, kernel-build-tools e go.
   Estimativa: 17-20G liberados no comeco, antes do out/ crescer.
   cts/test/frameworks/packages/external ficam (license metadata
   e copias leem deles durante o build).
2. Teto do ccache 6G -> 4G (a #34 terminou em 3.97G; teto menor
   impede crescer mais 2G, com eviction LRU do resto) e
   compressao nivel 1 -> 3.
3. Diagnostico: watchdog loga disco/RAM/swap a cada 10 min e, na
   parada por disco, `du` de out/ccache/prebuilts/.repo.

Validacao: `bash -n` OK; podador extraido e testado em estrutura
falsa (ninja falso referenciando jdk17/sdk/current/misc/common/
gradle usado/clang): forcados e sem-referencia removidos,
referenciados e protegidos mantidos. Incertezas: regra tardia
podendo ler arquivo podado por caminho implicito fora dos .ninja
(falha com arquivo faltando, ccache bancado, proxima run
ressincroniza); pico do empacotamento continua nunca visto e
pode passar da folga nova; ccache de 4G pode dar hit menor e
exigir outra run; nada prova compilar nem bootar. Push seria so
`scripts/build.sh` + `README.md`, aguardando aprovacao do Jadson;
RUN e dele, sem correcao depois do RUN.

## Auditoria run #35 (2026-12-27): poda pos-analise apagou os .a do Go

Print da run #35 (pacote da #34: poda pos-analise + ccache 4G):
morreu a 30% (43823/142525) em ~20min de build, com ccache hits
52.92% (49097/92768, cache 3.97/4.00G) -- o cache esta funcionando
muito bem; o erro foi da poda nova:
`build/soong/compliance/license_metadata_proto/license_metadata.pb.go`:
"could not import google.golang.org/protobuf/reflect/protoreflect
(file not found)" e idem `runtime/protoimpl`.

Causa: nao foi `prebuilts/go` (protegido na poda) nem a source do
modulo. Na arvore Android 13, `google.golang.org/protobuf` mora em
`external/golang-protobuf` (bootstrap_go_package
`golang-protobuf-reflect-protoreflect` e
`golang-protobuf-runtime-protoimpl`, deps declaradas do
`license_metadata_proto` em `build/soong/compliance`), fora do
alcance da poda. O que a poda apagou foi
`out/host/linux-x86/bin/go`, removido forcado na #34 sob a hipotese
errada de que os .a ali so serviam pra recompilar o soong_build.
Na verdade os .a dos bootstrap_go_package
(`out/host/linux-x86/bin/go/<modulo>/pkg/google.golang.org/protobuf/...`)
sao entrada de compilacao/link de ferramentas host
(`build_license_metadata` e outras blueprint_go_binary/
bootstrap_go_package) DURANTE o ninja principal -- as regras de
license metadata rodam ao longo do build inteiro. Pacote Go ainda
nao compilado quando a poda disparou (package.ninja + 180s) perdeu
os .a das dependencias e o compilador Go nao achou o import.

Correcao em `scripts/build.sh` (sem push, workflow nao muda):
tirar `out/host/linux-x86/bin/go` da lista forcada do
`prune_unused_prebuilts`, com o motivo registrado no script pra
nao voltar. O ganho de disco fica quase todo: os forcados grandes
continuam (remoteexecution-client 9.1G, abi-dumps 6.5G,
android-emulator 1.6G) mais os genericos sem referencia nos
.ninja; bin/go nunca foi medido, mas e ordens de grandeza menor
que os ~17-20G estimados. `prebuilts/go` e `prebuilts/go/*`
continuam protegidos no loop generico.

Validacao: `bash -n` OK; podador extraido e testado em estrutura
falsa com `out/host/linux-x86/bin/go/.../protoreflect.a` presente:
bin/go mantido, forcados e genericos sem referencia removidos,
referenciados e protegidos (go/clang/jdk17/sdk) mantidos.
Incertezas: outra regra tardia ainda pode ler arquivo podado por
caminho implicito (mesma incerteza da #34; falha com arquivo
faltando, ccache bancado, proxima run ressincroniza); pico do
empacotamento continua nunca visto; nada prova compilar nem
bootar. Push seria so `scripts/build.sh` + `README.md`,
aguardando aprovacao do Jadson; RUN e dele, sem correcao depois
do RUN.

## Auditoria run #36 (2026-12-27): poda liberou 22G, out/ cresceu mais

Print da run #36 (pacote da #35): guarda de disco parou controlado
(rc 125, 6.0G livres, 140G/146G), com `out/` 56G, `prebuilts` 28G,
ccache 3.3G (hits cumulativos 66.77%; hits novos da run ~86%:
56673 hits novos contra 8979 misses novos), `.repo` 1.4G. Ou seja:
a poda pos-analise liberou mais que os 17-20G estimados
(prebuilts 50G pos-sync -> 28G), mas o `out/` chegou a 56G antes
do fim e o pico de empacotamento (imagens + target-files + OTA
coexistindo) ainda nem chegou. Tempo nao e mais o problema com
86% de hits novos; so disco. Contas: base do runner ~26G + source
pos-poda (~50G: prebuilts 28G + external 11G + resto) + out/ 56G +
ccache 3.3G + swap 8G ~= 143G, fecha com os 140G usados/6G livres.

Correcao empacotada em `scripts/build.sh` (sem push, workflow nao
muda):

1. Poda pos-analise mais fina: `prebuilts` em profundidade 4/3/2/1
   (antes so 2/1, entao gradle-plugin 3.9G, maven_repo, misc,
   module_sdk, vndk e tools mantinham a arvore inteira por uma
   unica referencia nos .ninja). Referencias extraidas dos .ninja
   uma unica vez (grep por candidato competiria com o build).
   Toolchain com caminho implicito protegido inteiro: clang, jdk,
   go, rust (206 chamadas rustc no log da #31, sysroot implicito),
   sdk current/tools, build-tools, kernel-build-tools, gcc, ndk.
   Estimativa: 4-8G a mais (gradle-plugin e o maior alvo; log da
   #31 so mostra license metadata + deps jar dele).
2. `external/*` sem referencia nos .ninja e `cts`/`test`/
   `platform_testing` inteiros pos-analise (cts 1.7G + test 358M;
   log da #31: so referencias de parse de Android.mk, nada
   executado no bacon). External so em profundidade 2: subdir
   pode ser header alcancado via `-I` do projeto pai. Estimativa:
   3-6G.
3. `out/target/product/a10/symbols/` (copias unstripped pra
   debug/tombstone; nao entram no zip do bacon nem no
   target-files) apagado em loop pelo podador, so sob pressao de
   disco (<12G livres) e so arquivo com >10min. Tamanho nunca
   medido; estimativa 3-8G ao longo da run.
4. Diagnostico: `du` detalhado pre/pos-poda e na parada por disco
   (`out/*`, `out/target/product/a10/*`, `prebuilts/*`), pra
   proxima auditoria ter os numeros que faltaram nesta (a % exata
   da parada e o breakdown dos 28G de prebuilts nao aparecem no
   print).

Avaliado e nao aplicado: `WITH_DEXPREOPT=false`/boot-img-only
(economia estimada 0.5-1.5G, piora primeira subida e uso de apps
no A10 de 2GB, que e o criterio do Jadson); reduzir swap do
script (libera 2-4G, mas pico de RAM de link/dex em -j2 nao foi
medido e OOM ja matou runs); apagar .o de intermediates por idade
(link pronto pode esperar horas na fila do -j2; .o apagado =
arquivo faltando no link); trocar flag de debug `-g` (invalida
os 86% de hits do ccache e o tempo volta a nao caber).

Validacao: `bash -n` OK; podador extraido e testado em estrutura
falsa (referenciados e protegidos mantidos, forcados/finos sem
referencia removidos, external usado mantido). Incertezas: regra
tardia lendo arquivo podado por caminho implicito continua
possivel (falha com arquivo faltando, ccache bancado, proxima
run ressincroniza); tamanho real de symbols/ e do ganho fino so
o proximo log mostra; pico de empacotamento continua nunca
visto e pode passar da folga nova; nada prova compilar nem
bootar. Push seria so `scripts/build.sh` + `README.md`,
aguardando aprovacao do Jadson; RUN e dele, sem correcao depois
do RUN.

## Auditoria run #37 (2026-12-27): poda fina apagou header de test/ usado pelo bacon

Print da run #37 (pacote da #36: poda fina + external/cts/test +
symbols): morreu a 6% (8892/142525) em ~20min, ccache hits
65.82% (106316/161515, cache 3.54/4.00G), erro de compilacao:
`#include <libvts_vintf_test_common/common.h>` nao encontrado
(1 error, ninja exit 1).

Causa: a correcao da #36 apagou `cts`, `test` e
`platform_testing` INTEIROS, forcados, sob a evidencia fraca de
que o log da #31 so mostrava referencias de parse de Android.mk.
O header mora em
`test/vts-testcase/hal/treble/vintf/libvts_vintf_test_common/include/`
e quem inclui nao e teste nenhum: e
`system/libvintf/AssembleVintf.cpp` (libassemblevintf, base da
ferramenta host `assemble_vintf` que gera manifest VINTF durante
o build), que linka `libvts_vintf_test_common` como static_lib.
Ou seja, `test/` contem header/lib consumidos pelo bacon via
`-I` e `static_libs`, mesmo sem nenhum teste compilar. Mesmo
padrao das #35 (bin/go) e da licao antiga: arvore de teste nao e
arvore morta.

Correcao em `scripts/build.sh` (sem push, workflow nao muda):
`cts`/`test`/`platform_testing` saem da lista forcada e passam
pelo mesmo crivo do `external`: poda so de filho direto
(`cts/*`, `test/*`, `platform_testing/*`) sem referencia literal
nos `.ninja`, com a extracao de referencias ampliada pra esses
prefixos (o `-Itest/vts-testcase/.../include` aparece literal no
comando). Filho direto e o limite seguro: candidato ancestral de
qualquer referencia casa por prefixo e fica inteiro; podar mais
fundo apagaria header dentro de um `-I` referenciado. Ganho de
disco quase todo mantido (cts 1.7G + test 358M; so os filhos
referenciados ficam, ex. `test/vts-testcase`). Forcados grandes
(remoteexecution-client/abi-dumps/android-emulator), poda fina de
prebuilts, external e symbols intactos.

Validacao: `bash -n` OK; podador extraido e testado em estrutura
falsa com ninja referenciando o `-I` do libvts_vintf_test_common,
`cts/hostsidetests` e `platform_testing/used`:
`test/vts-testcase` e os referenciados mantidos, `test/mlts`,
`cts/tests`, `platform_testing/unused`, forcados e external sem
referencia podados. Incertezas: outro filho de cts/test/
platform_testing pode ser lido por caminho implicito fora dos
.ninja (mesma incerteza de sempre; falha com arquivo faltando,
ccache bancado, proxima run ressincroniza); ganho real so o
proximo log mostra; pico de empacotamento continua nunca visto;
nada prova compilar nem bootar. Push seria so
`scripts/build.sh` + `README.md`, aguardando aprovacao do Jadson;
RUN e dele, sem correcao depois do RUN.

## Auditoria run #38 (2026-12-28): 81%, guarda de disco de novo

Relato do Jadson: erro de espaco em 81% — recorde (a #31 tinha
70%). Sem log ainda. Contas com os numeros conhecidos: pos-poda
na #37 eram 53G livres de 146G, com prebuilts retidos 29G (rust
6.5, sdk 3.6, gradle-plugin 3.5, clang 3.5, jdk 2.9, misc 2.6,
module_sdk 1.5, tools 1.3, runtime 974M, gcc 785M, vndk 641M,
go 593M) e external 11G (a poda de external quase nada liberou:
quase todo filho e referenciado). A #38 consumiu ~46G ate a
guarda parar (<6G livres), faltando 19% + empacotamento
(imagens + target-files + OTA coexistindo, pico nunca visto).
Ou seja: precisa de pelo menos mais alguns GB na margem, e o
pico final pode pedir bem mais que isso.

Correcao conservadora em `scripts/build.sh` (sem push, workflow
nao muda), sem arvore inteira e sem forcado novo:

1. `symbols/` mais cedo e mais apertado: limiar 12G -> 20G
   livres, idade minima 10 -> 2min, intervalo 120 -> 60s. Na
   fase final de link muitos symbols nascem em minutos e ficavam
   retidos pelo `>10min` justamente quando o disco aperta.
2. Teto do ccache 4G -> 3G com `ccache -c` apos o `-M` (sem
   cleanup o teto novo nao libera o cache restaurado de 3.54G).
   Libera ~0.5G ja e impede crescer mais ~0.5G. Miss so
   recompila; custo e hit um pouco menor se esta run falhar.
3. Poda filho-direto-sem-referencia (mesmo crivo de
   external/cts/test, que passou ate 81% sem arquivo faltando)
   estendida pra frameworks/packages/system/hardware/vendor/
   device/art/bionic/libcore/toolchain/build/kernel, e
   prebuilts em profundidade 5 (antes 4). Filho referenciado
   fica inteiro — ex. `packages/apps` inteiro fica porque
   Settings e referenciado, entao o ganho em packages e
   limitado por desenho. Estimativa conjunta 1.5-6G, nao medido
   (log da #37 so tem du de packages 2.2G, frameworks 1.6G,
   vendor 769M pos-sync; resto sem du).
4. Coleta com `mv` em vez de `cp` do zip (mesmo disco; duplicar
   ~1.5-2G na coleta pode falhar depois do build fechar) e
   limpeza inicial extra do runner (codeql/vcpkg/.dotnet/apt
   lists, ganho nao medido).
5. Diagnostico na parada por disco ampliado: intermediates,
   host, obj, symbols e as arvores de source retidas.

Avaliado e nao aplicado: cortar o swap extra do script (4 GB)
— na #37 o swap usado bateu 7Gi durante a analise do Soong com
total de 10Gi; cortar arrisca OOM/thrashing na analise e no
link/dex final, cujo pico de RAM nao foi visto. Baixar a guarda
de 6G tambem nao: ela protege o save do ccache e o log.

Validacao: `bash -n` OK; podador extraido e testado em estrutura
falsa com referencias as arvores novas: referenciados e
protegidos mantidos, filhos sem referencia podados, profundidade
5 podando irmao fundo sem referencia. Estimativa total do
pacote: ~3-10G na margem — pode nao bastar pro pico de
empacotamento. O que falta pra decidir um corte maior com
evidencia e o log da #38, especificamente o `du` da parada por
disco (`out/*`, `out/target/product/a10/*` com obj/symbols,
prebuilts retidos) e a %/acao exata da parada: e ele que mostra
onde os ~46G foram e qual e o maior alvo seguro restante.
Push seria so `scripts/build.sh` + `README.md`, aguardando
aprovacao do Jadson; RUN e dele, sem correcao depois do RUN.
