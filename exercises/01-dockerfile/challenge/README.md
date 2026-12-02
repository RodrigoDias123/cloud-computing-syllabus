# Session 01: Images and the Dockerfile — challenge

> Enunciado copiado do [README da raiz](../../../README.md#session-01-images-and-the-dockerfile). As secções a partir de **Submission** são para tu preencheres.

## Challenge (optional)

Folder: `exercises/01-dockerfile/challenge/`

**Goal.** Find out how small the vote image can get, and what you give up.

**Tasks.**

1. Build vote three ways: on `python:3.14-slim`, on `python:3.14-alpine`, and as a multi-stage build whose final stage is `gcr.io/distroless/python3-debian13` (install the dependencies into a virtual environment in the build stage and copy it).
2. For each, record the image size, the time of a clean build (`--no-cache`), and whether `docker exec -it <container> sh` works.
3. Explain which one you would use in production and why.

**Deliverables.** The three Dockerfiles and a `README.md` with the table and the explanation.

---

# Submission

## Files

<!-- TODO: lista cada ficheiro que entregas. -->

## Commands and outputs

<!-- TODO: comandos e outputs, como texto em blocos de código. -->

```text
```

## Explanation

<!-- TODO: a explicação pedida nas tarefas. -->

## AI usage

<!-- TODO: que ferramenta usaste, para quê, e o que mudaste no que ela te deu. -->
