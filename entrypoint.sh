# Added ttyd for sysop console over web
# Add configuration update for mysql / mariadb connection
# Fix removal of lck lock file for mojo branch
sleep 10

SPIDER_INSTALL_DIR=${SPIDER_INSTALL_DIR:-/spider}

# generate config file using parameters passed via environment variables
[ ! -f  ${SPIDER_INSTALL_DIR}/local/Listeners.pm -o "${OVERWRITE_CONFIG}" = "yes" ] && \
cat << EOF > ${SPIDER_INSTALL_DIR}/local/Listeners.pm
package main;

use vars qw(@listen);

@listen = (
    ["0.0.0.0", ${CLUSTER_PORT:-7300}],
);

1;
EOF

# call signs and locator should be all upper case
CLUSTER_CALLSIGN=$(echo ${CLUSTER_CALLSIGN} | tr '[a-z]' '[A-Z]')
CLUSTER_SYSOP_CALLSIGN=$(echo ${CLUSTER_SYSOP_CALLSIGN} | tr '[a-z]' '[A-Z]')
CLUSTER_LOCATOR=$(echo ${CLUSTER_LOCATOR} | tr '[a-z]' '[A-Z]')

# escape e-mail addresses to avoid Perl warnings
CLUSTER_SYSOP_EMAIL=$(echo ${CLUSTER_SYSOP_EMAIL} | sed 's/\@/\\\\@/g')
CLUSTER_SYSOP_BBS_ADDRESS=$(echo ${CLUSTER_SYSOP_BBS_ADDRESS} | sed 's/\@/\\\\@/g')
CLUSTER_REG_EMAIL_USER=$(echo ${CLUSTER_REG_EMAIL_USER} | sed 's/\@/\\\\@/g')
CLUSTER_REG_EMAIL_FROM=$(echo ${CLUSTER_REG_EMAIL_FROM} | sed 's/\@/\\\\@/g')
CLUSTER_REG_EMAIL_ADMIN=$(echo ${CLUSTER_REG_EMAIL_ADMIN} | sed 's/\@/\\\\@/g')

[ ! -f  ${SPIDER_INSTALL_DIR}/local/DXVars.pm -o "${OVERWRITE_CONFIG}" = "yes" ] && \
sed -e "s/\(\$mycall[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_CALLSIGN}\";/" \
    -e "s/\(\$myname[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_SYSOP_NAME}\";/" \
    -e "s/\(\$myalias[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_SYSOP_CALLSIGN}\";/" \
    -e "s/\(\$mylatitude[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_LATITUDE:-0}\";/" \
    -e "s/\(\$mylongitude[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_LONGITUDE:-0}\";/" \
    -e "s/\(\$myqth[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_QTH}\";/" \
    -e "s/\(\$mylocator[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_LOCATOR}\";/" \
    -e "s/\(\$myemail[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_SYSOP_EMAIL}\";/" \
    -e "s/\(\$mybbsaddr[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_SYSOP_BBS_ADDRESS}\";/" \
    -e "s/\(\#\$dsn[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_DSN}\";/" \
    -e "s/\(\#\$dbuser[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_DBUSER}\";/" \
    -e "s/\(\#\$dbpass[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_DBPASS}\";/" \
    -e "s/\(\$reg_enable[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_REG_ENABLE}\";/" \
    -e "s/\(\$reg_email_enable[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_REG_EMAIL_ENABLE}\";/" \
    -e "s/\(\$reg_email_smtp[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_REG_EMAIL_SMTP}\";/" \
    -e "s/\(\$reg_email_port[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_REG_EMAIL_PORT}\";/" \
    -e "s/\(\$reg_email_user[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_REG_EMAIL_USER}\";/" \
    -e "s/\(\$reg_email_pass[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_REG_EMAIL_PASS}\";/" \
    -e "s/\(\$reg_email_from[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_REG_EMAIL_FROM}\";/" \
    -e "s/\(\$reg_email_admin[[:space:]]*=[[:space:]]*\).*$/\1\"${CLUSTER_REG_EMAIL_ADMIN}\";/" \
   < ${SPIDER_INSTALL_DIR}/perl/DXVars.pm.issue > ${SPIDER_INSTALL_DIR}/local/DXVars.pm

# $root => SPIDER_INSTALL_DIR
#sed -i "s/dbname\=\$root/dbname\=\\"${SPIDER_INSTALL_DIR}"/g" ${SPIDER_INSTALL_DIR}/local/DXVars.pm
# sqlite => SQLite
sed -i "s/dbi\:sqlite\:dbname\=/dbi\:SQLite\:dbname\=/g" ${SPIDER_INSTALL_DIR}/local/DXVars.pm

# Remove leading# 
sed -i "/^#\$dsn/s/^#*//g" ${SPIDER_INSTALL_DIR}/local/DXVars.pm
sed -i "/^#\$dbuser/s/^#*//g" ${SPIDER_INSTALL_DIR}/local/DXVars.pm
sed -i "/^#\$dbpass/s/^#*//g" ${SPIDER_INSTALL_DIR}/local/DXVars.pm
sed -i "/^#\$Internet::contest_host/s/'//g" ${SPIDER_INSTALL_DIR}/local/DXVars.pm
sed -i "/^#\s*\$reqreg/s/^#\s*//g" ${SPIDER_INSTALL_DIR}/local/DXVars.pm
sed -i "/^#\s*\$passwdreq/s/^#\s*//g" ${SPIDER_INSTALL_DIR}/local/DXVars.pm

# clean stale lock file
[ -f ${SPIDER_INSTALL_DIR}/local/cluster.lck ] && rm -f ${SPIDER_INSTALL_DIR}/local/cluster.lck

# Mojo has another lck file location
[ -f ${SPIDER_INSTALL_DIR}/local_data/cluster.lck ] && rm -f ${SPIDER_INSTALL_DIR}/local_data/cluster.lck


#Start cluster
cd ${SPIDER_INSTALL_DIR}/perl && \
if [ -z "${CLUSTER_UPDATE}" ]; then ./create_sysop.pl ;fi && \
./cluster.pl &

#Start dxweb
export DXS_HOST=127.0.0.1
export DXS_PORT=27754
export HTTP_HOST=0.0.0.0
export HTTP_PORT=7480
export DXWEB_SCHEME=http
export MOJO_REVERSE_PROXY=1
cd ${SPIDER_INSTALL_DIR}/dxweb && \
./start.pl &

#Start dxweb admin
export DXS_HOST=127.0.0.1
export DXS_PORT=27754
export DXWEB_HOST=0.0.0.0
export DXWEB_PORT=7481
export DXWEB_CLIENT_PORT=7480
export DXWEB_CLIENT_SCHEME=http
export DXWEB_CLIENT_HOST=127.0.0.1
export DXWEB_SCHEME=http
export MOJO_REVERSE_PROXY=1
cd ${SPIDER_INSTALL_DIR}/dxweb-admin && \
./admin.pl &

wait -n
exit $?

sleep 3

