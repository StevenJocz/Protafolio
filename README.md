# Portafolio — Steven Jocz

Sitio estático (HTML + CSS + JS) servido con nginx en Docker.
Publicado en https://portafolio.stereoface.online

## Despliegue continuo

Cada push a `main` ejecuta `.github/workflows/deploy.yml` en un runner propio
(label `portafolio`) que corre `deploy/update.sh` en el servidor:
`git merge --ff-only`, `docker compose up -d --build` y espera a que el
contenedor `portafolio-web` quede `healthy`.

- Contenedor: `portafolio-web`
- Puerto: `127.0.0.1:3320` (nginx interno, puerto 80)
- Red: `backend` (Nginx Proxy Manager lo alcanza como `portafolio-web:80`)

`Hoja_de_Vida_Steven_Espinal.pdf` es la hoja de vida (no se sirve en el sitio).

Los cambios en `main` se publican solos en unos segundos.
