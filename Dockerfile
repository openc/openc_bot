FROM ruby:2.6.3

# Buster apt mirrors are archived; ruby:2.6.3 still uses buster.
RUN sed -i -e 's|deb.debian.org|archive.debian.org|g' -e 's|security.debian.org|archive.debian.org|g' /etc/apt/sources.list && \
    echo 'Acquire::Check-Valid-Until "false";' > /etc/apt/apt.conf.d/99no-check-valid-until && \
    apt-get update && \
    apt-get install -y build-essential libsqlite3-dev sqlite3 git openssh-client && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /app

# Configure bundler
ENV BUNDLE_JOBS=4
ENV BUNDLE_RETRY=3
ENV BUNDLE_PATH=/app/vendor/bundle
ENV BUNDLE_APP_CONFIG=/app/.bundle

# Don't run bundle install during build - we'll do it at runtime
# when the full codebase is mounted as a volume

CMD ["bash"] 