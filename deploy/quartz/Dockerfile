FROM node:22-alpine

# inotifywait for change detection (fallback: polling loop, see entrypoint)
RUN apk add --no-cache inotify-tools

WORKDIR /builder
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
