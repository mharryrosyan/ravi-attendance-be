ARG PHP_IMAGE=webdevops/php-apache@sha256:8846fc5acc3f67eabfff66fdb1d05790daef4d7f5bd9a706eb53442dc5038b02
FROM ${PHP_IMAGE}
LABEL ravi.project="attendance" ravi.role="php"
WORKDIR /app
COPY . /app/
ENV COMPOSER_ALLOW_SUPERUSER=1
RUN test -s src/config/log_settings.php && composer install -d src --no-interaction --prefer-dist \
 && composer install -d devTools/core --no-interaction --prefer-dist \
 && composer check-platform-reqs -d src \
 && mkdir -p /public /app/src/cache /app/src/log /app/src/config /app/lib/confs/cryptokeys \
 && ln -s /app/web /public/attendance \
 && chown -R application:application /app \
 && test ! -e /app/web/dist
USER application
ENTRYPOINT ["php"]
CMD ["-S", "0.0.0.0:8080", "-t", "/public"]
