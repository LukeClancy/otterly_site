# Runs compose_config so the host only needs docker, not sops or age.
FROM alpine:3.24

RUN apk add --no-cache bash sops age git
WORKDIR /app

CMD vm/utils/compose_config $PROJECT_ENV
