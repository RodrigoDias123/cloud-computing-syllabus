# Session 03: Docker Compose — challenge

> Enunciado copiado do [README da raiz](../../../README.md#session-03-docker-compose). As secções a partir de **Submission** são para tu preencheres.

## Challenge (optional)

Folder: `exercises/03-compose/challenge/`

**Goal.** Put a reverse proxy in front of the scaled vote service and watch it spread the load.

**Tasks.**

1. Add an `nginx` service that is the only one publishing a port, and that forwards to `vote:8080`. Remove the published port from vote.
2. Scale vote to 3 and send traffic with the load generator in `app/seed/`, from your machine to the port nginx publishes (see `app/seed/README.md`).
3. Count how many requests each vote container answered (`docker compose logs vote`) and explain the result. Then find out how nginx resolves `vote` and what happens to that when you scale from 3 to 5 while nginx is running.

**Deliverables.** `compose.yaml`, the nginx configuration, and a `README.md` with the counts and the explanation.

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
