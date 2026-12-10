# Updating the base image:
# 1. There are a lot of docker images under elixir. First [check what version of elixir you want](https://github.com/elixir-lang/elixir/releases). Then under https://hub.docker.com/r/hexpm/elixir/tags add that in the search box. Then find the erlang version you want.[Use hexdocs documentation, make sure its on the correct version](https://elixir.hexdocs.pm/1.20.3/compatibility-and-deprecations.html), there is a compatibility chart. [See erlang minor version](https://github.com/erlang/otp/releases)
# 2. The docs in that second link note that all Elixir v1 releases are backwards compatible, so theres no good reason to stay on an old version. Erlang is lower down than we would deal with.
# 3. Final search string: `1.20.3-erlang-29.0.5-alpine`, final resulting tag: `1.20.3-erlang-29.0.5-alpine-3.24.1`.
#
# - the files are not in here on first build pass, they come in on a bind mount. Good for when you care more about devops and less about passing around an easily executable docker image.

FROM hexpm/elixir:1.20.3-erlang-29.0.5-alpine-3.24.1 AS base

RUN apk add --no-cache build-base git bash inotify-tools nodejs npm nano curl
WORKDIR /app
RUN mix local.hex --force && mix local.rebar --force
EXPOSE 4000

FROM base AS development
RUN apk add --no-cache bash sops age
RUN curl -fsSL https://claude.ai/install.sh | bash
# support for the elixir / phoenix plugins (ecto, elixir, and lv by oliver-kriska)
RUN apk add --no-cache jq perl

# Add doc lookup for the agent. Only the binary lives in the image: the docsets
# are in $DEDOC_HOME, bind-mounted from the host (~/.dedoc) and filled in by
# vm/utils/ai_setup (run by vm/utils/serve at container start).
ENV DEDOC_HOME=/root/.dedoc
RUN curl -fsSL -o /tmp/dedoc.zip https://github.com/toiletbril/dedoc/releases/download/0.2.9/dedoc-x86_64-linux-musl.zip \
    && unzip -q /tmp/dedoc.zip -d /usr/local/bin \
    && rm /tmp/dedoc.zip \
    && chmod +x /usr/local/bin/dedoc

# stay up if the server fails so you can shell in and fix it.
#  logs: docker container logs otterly --follow
CMD ["sh", "-c", "vm/utils/serve development || exec sleep infinity"]

FROM base AS production
COPY . .
RUN MIX_ENV=prod mix setup
RUN MIX_ENV=prod mix compile
CMD ["vm/utils/serve", "production"]
