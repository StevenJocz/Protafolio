FROM nginx:1.27-alpine
COPY index.html sweet-tape-version.html /usr/share/nginx/html/
COPY shots/ /usr/share/nginx/html/shots/
