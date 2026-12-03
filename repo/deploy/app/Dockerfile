# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 老夫 <2379731846@qq.com>
# 纯标准库应用：无 pip 依赖，构建秒级，内存占用 ~20MB
FROM python:3.12-slim
WORKDIR /srv
COPY ledger_hash.py ledger_store.py app.py legal.py agent.md audit.md resources.md ./
# 欢迎层的三屏图（桌面版 + 手机版各三张）。文件名在 app.py 的 WELCOME_IMAGES
# 白名单里点名；换图要连白名单一起换，表外名字一律 404。
COPY images/ ./images/
COPY data/ ./data/
# 页面文案（2026-11-15）。镜像里带一份，是为了「没有挂载也能起来」：
# 线上 compose 会把 ./app/content 只读挂到 /srv/content 并置 CONTENT_DIR，
# 此时镜像内这份被遮蔽，改文案只需同步文件、热加载生效，不必重建镜像。
COPY content/ ./content/
ENV PORT=8000
EXPOSE 8000
# 容器内也只读运行（非 root）。
# uid/gid 固定为 999：宿主 ./app/visits 目录要 chown 成同一个 uid 才写得进。
# 不固定的话，基础镜像或 useradd 的策略一变，写权限会静默失效——现象是
# 「访问计数一直不显示」，而容器 healthy、日志里只有一句 visits 不可用。
# /srv/visits 预建在这里，一是让 bind mount 落在一个已存在且归属正确的目录上，
# 二是本地裸跑（不挂卷）时也能写。
RUN groupadd -g 999 appuser \
 && useradd -r -u 999 -g appuser -s /usr/sbin/nologin appuser \
 && mkdir -p /srv/visits \
 && chown -R appuser:appuser /srv
USER appuser
CMD ["python", "app.py"]
