ARG WEBTOP_IMAGE=lscr.io/linuxserver/webtop:ubuntu-xfce
FROM ${WEBTOP_IMAGE}

COPY --chmod=0644 scripts/create-xfwm-theme.py /tmp/create-xfwm-theme.py
RUN python3 /tmp/create-xfwm-theme.py \
      /usr/share/themes/Default-xhdpi/xfwm4 \
      /usr/share/themes/Coccoc-Large/xfwm4 \
    && rm /tmp/create-xfwm-theme.py

COPY --chmod=0755 scripts/desktop-config.sh /custom-cont-init.d/50-desktop-config.sh
COPY assets/touch-ui.css /etc/xdg/gtk-3.0/gtk.css

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      ca-certificates curl gnupg; \
    curl --fail --location --show-error --silent \
      --proto '=https' --proto-redir '=https' \
      https://browser-linux.coccoc.com/deb/public.gpg \
      --output /tmp/coccoc-browser.asc; \
    gpg --dearmor --yes \
      --output /usr/share/keyrings/coccoc-browser.gpg \
      /tmp/coccoc-browser.asc; \
    printf '%s\n' \
      'deb [arch=any signed-by=/usr/share/keyrings/coccoc-browser.gpg] https://browser-linux.coccoc.com/deb/ stable main' \
      > /etc/apt/sources.list.d/coccoc-browser.list; \
    apt-get update; \
    apt-get install -y --no-install-recommends coccoc-browser-stable; \
    apt-get purge -y --auto-remove gnupg; \
    install -d -m 0755 /etc/opt/coccoc/policies/managed; \
    printf '%s\n' \
      '{"DownloadDirectory":"/downloads","PromptForDownloadLocation":false}' \
      > /etc/opt/coccoc/policies/managed/downloads.json; \
    rm -f /tmp/coccoc-browser.asc; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/*
