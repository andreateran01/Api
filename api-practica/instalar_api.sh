#!/bin/bash

echo "========================================"
echo "   INSTALADOR AUTOMÁTICO API LIBROS"
echo "========================================"

# Actualizar sistema
apt-get update -y
apt-get upgrade -y

# Instalar Apache
echo "[1/7] Instalando Apache..."
apt-get install -y apache2

# Instalar MariaDB
echo "[2/7] Instalando MariaDB..."
apt-get install -y mariadb-server mariadb-client

# Instalar PHP y extensiones necesarias
echo "[3/7] Instalando PHP y módulos..."
apt-get install -y php php-cli php-common php-mysql php-mbstring php-xml php-curl php-zip php-bcmath unzip git curl

# Instalar Composer
echo "[4/7] Instalando Composer..."

cd /tmp

curl -sS https://getcomposer.org/installer -o composer-setup.php

php composer-setup.php --quiet

mv composer.phar /usr/local/bin/composer

chmod +x /usr/local/bin/composer

# Iniciar servicios
systemctl enable apache2
systemctl start apache2

systemctl enable mariadb
systemctl start mariadb

# Crear base de datos
echo "[5/7] Creando base de datos api1..."

mysql -u root <<SQL
CREATE DATABASE IF NOT EXISTS api1;
SQL

# Clonar repositorio
echo "[6/7] Descargando proyecto..."

cd /var/www

rm -rf Api

git clone https://github.com/andreateran01/Api.git

cd Api/api-practica

# Instalar dependencias Laravel
echo "Instalando dependencias del proyecto..."

composer install --no-dev --optimize-autoloader --no-interaction

# Configuración Laravel
echo "Configurando entorno Laravel..."

cp .env.example .env

php artisan key:generate

sed -i 's/^DB_DATABASE=.*/DB_DATABASE=api1/' .env

php artisan config:clear
php artisan cache:clear

# Ejecutar migraciones
echo "Ejecutando migraciones..."

php artisan migrate --force

# Permisos
echo "Asignando permisos..."

chown -R www-data:www-data /var/www/Api

chmod -R 775 storage
chmod -R 775 bootstrap/cache

# Configurar Apache
echo "[7/7] Configurando Apache..."

cat <<EOF > /etc/apache2/sites-available/api-libros.conf
<VirtualHost *:80>

    ServerAdmin webmaster@localhost

    DocumentRoot /var/www/Api/api-practica/public

    <Directory /var/www/Api/api-practica/public>
        AllowOverride All
        Require all granted
    </Directory>

    ErrorLog \${APACHE_LOG_DIR}/api_error.log
    CustomLog \${APACHE_LOG_DIR}/api_access.log combined

</VirtualHost>
EOF

a2enmod rewrite

a2dissite 000-default.conf

a2ensite api-libros.conf

systemctl restart apache2

echo ""
echo "========================================"
echo " INSTALACIÓN FINALIZADA CORRECTAMENTE "
echo "========================================"
echo ""
echo "La API está disponible en:"
echo "http://IP_DEL_SERVIDOR/api/libros"
