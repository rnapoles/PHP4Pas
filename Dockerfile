ARG PHP_VERSION=8.3
FROM php:${PHP_VERSION}-cli-bookworm
RUN apt-get update \
 && apt-get install -y --no-install-recommends fpc make \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --chown=www-data:www-data . .
RUN chown www-data:www-data /app
USER www-data
CMD ["make", "test"]
