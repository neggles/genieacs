ARG NODE_VERSION=20
ARG BASE_IMAGE=node:${NODE_VERSION}-trixie

# settings for apt (inheritable by all images)
ARG DEBIAN_FRONTEND="noninteractive"
ARG DEBIAN_PRIORITY="critical"
# npm
ARG NPM_CONFIG_AUDIT=false
ARG NPM_CONFIG_FUND=false


FROM ${BASE_IMAGE} AS builder

# Set shell
SHELL ["/bin/bash", "-ceuxo", "pipefail"]

# inherit build args
ARG DEBIAN_FRONTEND
ARG DEBIAN_PRIORITY
ARG NPM_CONFIG_AUDIT
ARG NPM_CONFIG_FUND

# set up npm global install location to be in the user's home directory (optional but recommended)
ENV NPM_CONFIG_PREFIX=/.npm-global
ENV PATH=${NPM_CONFIG_PREFIX}/bin:${PATH}

# copy in the app source
COPY . /app

# set working directory to where the app is
WORKDIR /app

# install deps
RUN npm ci

# run build script to create production build in dist/
RUN npm run build

# remove the git dir (build demands it annoyingly)
RUN rm -rf .git

FROM ${BASE_IMAGE} AS app

# install some convenience tools
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    apt-get update && \
    apt-get install -y --no-install-recommends \
        nano \
        net-tools \
        procps \
        curl \
        ca-certificates

# copy built app from builder stage
COPY --chown=1000:1000 --from=builder /app /app

# ensure the data directory exists and the repo is owned by the non-root user (important for running as non-root and for volume permissions)
RUN mkdir -p /app/data && chown -R node:node /app

# symlink dist/bin/genieacs-* to /usr/local/bin so they can be run directly (optional but convenient)
RUN ln -s /app/dist/bin/genieacs-* /usr/local/bin/

# switch to non-root user for better security
USER 1000:1000

# app env defaults
ENV NODE_ENV=production
ENV GENIEACS_EXT_DIR=/app/data/ext

# make data directory a volume so it can be persisted and shared with the host
VOLUME "/app/data"

# set entrypoint script
ENTRYPOINT ["/app/docker/entrypoint.sh"]

# default to a shell for ease of debugging and development (overridden by compose)
CMD ["/usr/bin/bash", "-l"]
