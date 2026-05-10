FROM nginx:1.21-alpine

COPY index.html /usr/share/nginx/html/index.html
COPY entrypoint.sh /entrypoint.sh

RUN chmod +x /entrypoint.sh

USER root

EXPOSE 80

ENTRYPOINT ["/entrypoint.sh"]
