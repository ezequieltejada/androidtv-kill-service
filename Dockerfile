FROM ubuntu:24.04

RUN apt-get update && \
    apt-get install -y --no-install-recommends adb net-tools iputils-ping nmap && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

WORKDIR /workspace
ENTRYPOINT ["/bin/bash"]
