FROM alpine:latest

ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8
ENV LC_CTYPE=C.UTF-8

ARG SPIDER_GIT_REPOSITORY=git://scm.dxspider.org/spider

# SPIDER_VERSION can be "mojo" or "master"
ARG SPIDER_VERSION=mojo

ARG SPIDER_INSTALL_DIR=${SPIDER_INSTALL_DIR:-/spider}
ARG SPIDER_USERNAME=${SPIDER_USERNAME:-sysop}
ARG SPIDER_UID=${SPIDER_UID:-1000}

ENV DOCKERIZE_VERSION v0.13.0

RUN apk update \
    && apk add --no-cache \
    gcc \
    git \ 
    make \
    musl-dev \
    ncurses-dev \
    perl-app-cpanminus \
    nano \
    netcat-openbsd \
    perl-db_file \ 
    perl-ev \
    perl-dev \
    perl-digest-sha1 \
    perl-io-socket-ssl \
    perl-io-socket-inet6 \
    perl-io-tty \
    perl-archive-zip \
    perl-net-telnet \ 
    perl-timedate \
    perl-yaml-libyaml \
    perl-test-simple \ 
    perl-curses \ 
    perl-app-cpanminus \
    perl-mojolicious \
    perl-math-round \
    perl-json \
    mysql-client \
    mysql-dev \
    perl-dbd-mysql \ 
    perl-dbi musl \ 
    perl-dbd-sqlite \
    perl-net-cidr-lite \
    perl-json-xs \
    perl-html-parser \
    perl-libwww \
    perl-mailtools \
    perl-authen-sasl \
    perl-net-smtp-ssl \
    make \
    musl-dev \    
    ncurses-dev \
    mysql-dev \
    gcc \
    wget \
    openssl \
    && cpanm --no-wget Data::Structure::Util \
    && cpanm --no-wget Data::Dumper::Simple \
    && cpanm --no-wget Email::Sender \
    && adduser -D -u ${SPIDER_UID} -h ${SPIDER_INSTALL_DIR} ${SPIDER_USERNAME} \
    && git config --global --add safe.directory ${SPIDER_INSTALL_DIR} \
    && git clone -b ${SPIDER_VERSION} ${SPIDER_GIT_REPOSITORY} ${SPIDER_INSTALL_DIR} \
    && mkdir -p ${SPIDER_INSTALL_DIR}/local ${SPIDER_INSTALL_DIR}/local_cmd ${SPIDER_INSTALL_DIR}/local_data \
    && find ${SPIDER_INSTALL_DIR}/. -type d -exec chmod 2775 {} \; \ 
    && find ${SPIDER_INSTALL_DIR}/. -type f -name '*.pl' -exec chmod 775 {} \; \
    #&& (cd ${SPIDER_INSTALL_DIR}/src && make) \
    && wget -O - https://github.com/jwilder/dockerize/releases/download/$DOCKERIZE_VERSION/dockerize-alpine-linux-amd64-$DOCKERIZE_VERSION.tar.gz | tar xzf - -C /usr/local/bin \
    && apk del --purge \
    gcc \
    make \
    musl-dev \
    ncurses-dev \
    perl-app-cpanminus \
    perl-dev \
    wget \
    && rm -rf /var/cache/apk/* \
    && rm -rf /root/.cpanm


# Copy connection node files - cleanup
RUN rm -rf /spider/connect/*

# Copy node connection files over
COPY ./connect /spider/connect/

# Copy Message of the day file motd
COPY ./local_data/motd ${SPIDER_INSTALL_DIR}/data

# Copy Message of the day file motd_nor
COPY ./local_data/motd_nor ${SPIDER_INSTALL_DIR}/data

# Copy Startup script
COPY startup ${SPIDER_INSTALL_DIR}/scripts

# Copy user_default script
COPY user_default ${SPIDER_INSTALL_DIR}/scripts

# Copy .pl utilites
COPY ./local_cmd ${SPIDER_INSTALL_DIR}/local_cmd/

# Copy crontab
COPY crontab ${SPIDER_INSTALL_DIR}/local_cmd

# Permissions for spider 
RUN chown -R ${SPIDER_USERNAME}:${SPIDER_USERNAME} ${SPIDER_INSTALL_DIR}/.

USER ${SPIDER_UID}

# Set permissions on the mounted volumes
RUN chmod -R a+rwx /spider

# COPY entrypoint.sh file
COPY entrypoint.sh /entrypoint.sh

ENTRYPOINT ["dockerize", "-wait", "tcp://db:3306", "-timeout", "60s", "/bin/sh", "/entrypoint.sh"]
