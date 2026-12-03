# Session 02: Image security — challenge

> Enunciado copiado do [README da raiz](../../../README.md#session-02-image-security). As secções a partir de **Submission** são para tu preencheres.

## Challenge (optional)

Folder: `exercises/02-image-security/challenge/`

**Goal.** Scan what the vulnerability scan does not see: the Dockerfile itself, and the list of what is inside the image.

**Tasks.**

1. Run `trivy config` on your three Dockerfiles. Fix every finding of severity `HIGH` or above, or explain why it does not apply.
2. Generate a software bill of materials (SBOM) for the result image with `trivy image --format cyclonedx --output result.sbom.json`. Then scan the SBOM file instead of the image (`trivy sbom result.sbom.json`) and compare with the image scan.
3. Explain in a few sentences when scanning an SBOM is more useful than scanning the image.

**Deliverables.** The fixed Dockerfiles, `result.sbom.json`, and a `README.md` with the findings, the fixes and the explanation.

---

# Submission

Trivy **0.76.2**, scans feitos a **2026-12-03**. A imagem analisada é `result:2.0`, construída com o Dockerfile do exercício 02.

## Files

| File | What it is |
|------|------------|
| `vote.Dockerfile` | Dockerfile final do vote (exercício 02): `python:3.14-slim`, `USER 10001`. |
| `result.Dockerfile` | Dockerfile final do result (exercício 02): multi-stage `node:22-alpine`, sem npm/yarn/corepack em runtime, `USER 1000`. |
| `worker.Dockerfile` | Dockerfile final do worker (exercício 02): multi-stage Go, distroless `:nonroot`, `USER 65532`. |
| `result.sbom.json` | SBOM CycloneDX 1.7 da imagem `result:2.0`, com 57 componentes: 19 pacotes Alpine (`pkg:apk`), 37 pacotes npm (`pkg:npm`) e o componente da própria imagem. |
| `README.md` | Este ficheiro. |

## Commands and outputs

### Tarefa 1: `trivy config` aos Dockerfiles

```bash
trivy config --severity HIGH,CRITICAL exercises/02-image-security/challenge/
```

```text
Report Summary

┌───────────────────┬────────────┬───────────────────┐
│      Target       │    Type    │ Misconfigurations │
├───────────────────┼────────────┼───────────────────┤
│ result.Dockerfile │ dockerfile │         0         │
├───────────────────┼────────────┼───────────────────┤
│ vote.Dockerfile   │ dockerfile │         0         │
├───────────────────┼────────────┼───────────────────┤
│ worker.Dockerfile │ dockerfile │         0         │
└───────────────────┴────────────┴───────────────────┘
Legend:
- '-': Not scanned
- '0': Clean (no security findings detected)
```

**Não há achados `HIGH` nem `CRITICAL`**, por isso nenhum Dockerfile teve de mudar. As regras HIGH que costumam falhar já ficaram resolvidas no exercício 02:

- **DS-0002** (a imagem corre como root): os três têm `USER` com UID numérico não-root.
- **DS-0001** (`:latest`): todas as imagens base têm tag explícita.
- **DS-0029** (`apt-get install` sem `--no-install-recommends`): nenhum Dockerfile instala pacotes do sistema.

Sem o filtro de severidade aparece um único achado, igual nos três ficheiros:

```bash
trivy config exercises/02-image-security/challenge/
```

```text
DS-0026 (LOW): Add HEALTHCHECK instruction in your Dockerfile
DS-0026 (LOW): Add HEALTHCHECK instruction in your Dockerfile
DS-0026 (LOW): Add HEALTHCHECK instruction in your Dockerfile
```

Não corrigi este achado. É `LOW`, abaixo do limite da tarefa, e também não se aplica bem aqui:

- O Kubernetes (sessões 04 e seguintes) ignora o `HEALTHCHECK` do Dockerfile e usa as suas próprias `livenessProbe`/`readinessProbe`. O vote e o result já expõem endpoints para isso (`/healthz`, `/readyz`).
- No Compose, o healthcheck fica no `compose.yaml`, junto da configuração do serviço.
- O worker é distroless e não tem shell, `curl` nem `wget` que um `HEALTHCHECK CMD` pudesse chamar.

### Tarefa 2: SBOM do result e scan do SBOM

```bash
cd exercises/02-image-security/challenge
trivy image --format cyclonedx --output result.sbom.json result:2.0

trivy image --severity CRITICAL,HIGH result:2.0          # scan à imagem
trivy sbom  --severity CRITICAL,HIGH result.sbom.json    # scan ao SBOM
```

As vulnerabilidades encontradas são iguais nos dois scans (mesmos pacotes, CVEs e versões). Esta é a tabela do Alpine, a única com achados:

```text
result:2.0 (alpine 3.24.4)
==========================
Total: 7 (HIGH: 7, CRITICAL: 0)

┌───────────────┬─────────────────┬──────────┬────────┬───────────────────┬───────────────┬──────────────────────────────────────────────────────────────┐
│    Library    │  Vulnerability  │ Severity │ Status │ Installed Version │ Fixed Version │                            Title                             │
├───────────────┼─────────────────┼──────────┼────────┼───────────────────┼───────────────┼──────────────────────────────────────────────────────────────┤
│ busybox       │ CVE-2026-140044 │ HIGH     │ fixed  │ 1.37.0-r31        │ 1.37.0-r32    │ busybox: BusyBox: Information disclosure via unconfigured    │
│ busybox-binsh │                 │          │        │                   │               │ HTTP daemon document root                                    │
├───────────────┼─────────────────┤          │        ├───────────────────┼───────────────┼──────────────────────────────────────────────────────────────┤
│ libcrypto3    │ CVE-2026-107494 │          │        │ 3.5.9-r0          │ 3.5.10-r0     │ openssl: OpenSSL: Denial of Service via unbounded QUIC frame │
│               ├─────────────────┤          │        │                   ├───────────────┼──────────────────────────────────────────────────────────────┤
│               │ CVE-2026-124709 │          │        │                   │ 3.5.9-r2      │ openssl: openssl: Denial of Service via memory leak in QUIC  │
├───────────────┼─────────────────┤          │        │                   ├───────────────┼──────────────────────────────────────────────────────────────┤
│ libssl3       │ CVE-2026-107494 │          │        │                   │ 3.5.10-r0     │ openssl: OpenSSL: Denial of Service via unbounded QUIC frame │
│               ├─────────────────┤          │        │                   ├───────────────┼──────────────────────────────────────────────────────────────┤
│               │ CVE-2026-124709 │          │        │                   │ 3.5.9-r2      │ openssl: openssl: Denial of Service via memory leak in QUIC  │
├───────────────┼─────────────────┤          │        ├───────────────────┼───────────────┼──────────────────────────────────────────────────────────────┤
│ ssl_client    │ CVE-2026-140044 │          │        │ 1.37.0-r31        │ 1.37.0-r32    │ busybox: BusyBox: Information disclosure via unconfigured    │
│               │                 │          │        │                   │               │ HTTP daemon document root                                    │
└───────────────┴─────────────────┴──────────┴────────┴───────────────────┴───────────────┴──────────────────────────────────────────────────────────────┘
```

Os 37 pacotes npm (`next`, `pg`, etc.) têm 0 vulnerabilidades nos dois scans. Sem filtro de severidade, os dois scans dão o mesmo total:

```text
trivy image result:2.0        -> Total: 28 (UNKNOWN: 0, LOW: 10, MEDIUM: 11, HIGH: 7, CRITICAL: 0)
trivy sbom  result.sbom.json  -> Total: 28 (UNKNOWN: 0, LOW: 10, MEDIUM: 11, HIGH: 7, CRITICAL: 0)
```

**Comparação.**

| | `trivy image` | `trivy sbom` |
|---|---|---|
| Vulnerabilidades encontradas | 28 (7 HIGH, 0 CRITICAL) | 28 (7 HIGH, 0 CRITICAL), as mesmas |
| Precisa da imagem? | Sim: tem de a ler do Docker ou do registry e extrair as layers | Não: só precisa do ficheiro JSON (~80 KB) |
| Procura segredos? | Sim (coluna `Secrets` no relatório) | Não: o SBOM só lista pacotes, não guarda o conteúdo dos ficheiros |
| Nome do alvo | `result:2.0 (alpine 3.24.4)` | `result.sbom.json (alpine 3.24.4)` |

As vulnerabilidades encontradas são as mesmas porque o Trivy faz a mesma correspondência de pacotes contra a base de dados de CVEs nos dois casos. A diferença está na origem da lista de pacotes: no `trivy image` é extraída da imagem nesse momento, no `trivy sbom` é lida de um ficheiro gerado antes. O scan ao SBOM perde o que só se vê nos ficheiros (segredos, configuração) e só pode encontrar o que o SBOM registou.

Os 7 HIGH são do Alpine 3.24.4 da imagem base e todos têm versão corrigida (`fixed`). A forma de os eliminar é refazer a imagem com um `node:22-alpine` mais recente, ou acrescentar `apk upgrade --no-cache` no stage final. Não o fiz porque a tarefa só pede `CRITICAL` a zero.

## Explanation

Um SBOM é a lista de tudo o que está dentro da imagem (pacotes e versões), registada uma vez no momento do build. Fazer scan ao SBOM é mais útil do que fazer scan à imagem quando:

- **As vulnerabilidades novas aparecem depois do build.** A base de dados de CVEs muda todos os dias, mas o conteúdo da imagem não. Com o SBOM guardado, posso voltar a verificar todos os dias se as imagens em produção têm um CVE novo, sem fazer pull nem extrair GBs de layers. É muito mais rápido e barato.
- **Não tenho acesso à imagem.** Um fornecedor pode entregar o SBOM sem dar acesso ao registry, ou a imagem pode já ter sido apagada. Com o SBOM ainda consigo responder a "estamos afetados pelo CVE X?".
- **Preciso de inventário e auditoria.** O SBOM é um ficheiro normalizado (CycloneDX) que outras ferramentas leem, que se pode arquivar com cada release e que serve de prova do que foi entregue (é exigido cada vez mais em contratos e regulamentos).

O scan à imagem continua a ser necessário no build: vê os ficheiros reais, deteta segredos e não depende de o SBOM estar completo e atualizado. O fluxo certo é gerar o SBOM no CI com cada imagem e depois voltar a fazer scan só ao SBOM ao longo do tempo.

## AI usage

Usei o Claude Code (no VS Code) para verificar se o desafio cumpria o enunciado, correr os scans (`trivy config`, `trivy image`, `trivy sbom`), comparar os resultados e escrever o primeiro rascunho deste README. O `result.sbom.json` gerei-o eu. Revi os outputs e a explicação antes de entregar.
