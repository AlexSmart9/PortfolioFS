# 1. Imagen oficial actualizada
FROM php:8.3-apache

# 2. Dependencias del sistema y extensión de PostgreSQL
RUN apt-get update && apt-get install -y --no-install-recommends \
    libpq-dev \
    unzip \
    git \
    && docker-php-ext-install pdo pdo_pgsql \
    && rm -rf /var/lib/apt/lists/*

# 3. Configuración de Apache y fix de MPM en build-time
RUN a2dismod mpm_event mpm_worker 2>/dev/null || true \
    && a2enmod mpm_prefork rewrite

ENV APACHE_DOCUMENT_ROOT=/var/www/html/public
RUN sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf \
    && sed -ri -e 's!/var/www/!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf
RUN echo "ServerName localhost" >> /etc/apache2/apache2.conf


# 4. Configuración de producción de PHP (límites de subida y seguridad)
RUN { \
    echo "upload_max_filesize = 20M"; \
    echo "post_max_size = 25M"; \
    echo "display_errors = Off"; \
    echo "expose_php = Off"; \
    } > /usr/local/etc/php/conf.d/production.ini

# 5. Composer fijo en v2 y caché de dependencias
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
WORKDIR /var/www/html
COPY composer.json composer.lock ./
RUN composer install --no-dev --optimize-autoloader --no-interaction

# 6. Código de la aplicación y permisos
COPY . /var/www/html/
RUN chown -R www-data:www-data /var/www/html

# 7. Puerto y arranque directo
EXPOSE 80
CMD ["apache2-foreground"]