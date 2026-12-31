# skeletonkey — John the Ripper (jumbo) with OpenCL, in a container.
#
# Builds John from openwall upstream, so the image ships both CPU formats and
# the *-opencl (GPU) formats. Runs on plain Docker for CPU, or via the NVIDIA
# container runtime for GPU (see README for the OpenCL gotcha).
FROM ubuntu:24.04

# python3 + asn1crypto run John's *2john.py hash extractors (pfx2john.py needs
# asn1crypto); python-is-python3 satisfies their "#!/usr/bin/env python" shebang.
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      ca-certificates git build-essential libssl-dev zlib1g-dev yasm \
      libgmp-dev libpcap-dev libbz2-dev pkg-config \
      opencl-headers ocl-icd-opencl-dev clinfo \
      python3 python-is-python3 python3-asn1crypto \
 && rm -rf /var/lib/apt/lists/*

# Pin to a commit for reproducible builds if you like: --build-arg JOHN_REF=<sha>
ARG JOHN_REPO=https://github.com/openwall/john
ARG JOHN_REF=
RUN git clone --depth 1 "$JOHN_REPO" /opt/john \
 && if [ -n "$JOHN_REF" ]; then git -C /opt/john fetch --depth 1 origin "$JOHN_REF" && git -C /opt/john checkout "$JOHN_REF"; fi
WORKDIR /opt/john/src
RUN ./configure && make -sj"$(nproc)"
WORKDIR /opt/john/run

# The NVIDIA container runtime reads these to decide which driver capabilities
# to inject. "all" includes compute, which is what exposes the OpenCL ICD.
ENV NVIDIA_VISIBLE_DEVICES=all
ENV NVIDIA_DRIVER_CAPABILITIES=all

ENTRYPOINT ["./john"]
