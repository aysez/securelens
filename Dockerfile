# SecureLens deney ortamı: sb-heists (Hardhat) + değerlendirici (Python)
FROM node:20-bookworm
RUN apt-get update && apt-get install -y --no-install-recommends python3 python3-pip python3-venv git && rm -rf /var/lib/apt/lists/*
WORKDIR /work
COPY vendor/sb-heists/smartbugs-curated/0.4.x/package.json vendor/sb-heists/smartbugs-curated/0.4.x/package-lock.json /deps/
RUN cd /deps && npm ci --no-audit --no-fund
ENV NODE_PATH=/deps/node_modules
