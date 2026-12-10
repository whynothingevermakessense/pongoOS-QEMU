FROM debian:bookworm

RUN apt -y update && apt -y upgrade && \
    apt -y install automake make autoconf git wget tar xz-utils lzma libtinfo5 xxd && \
    mkdir -p /opt && \
    cd /opt && \
    wget https://github.com/sbingner/llvm-project/releases/download/v10.0.0-1/linux-ios-arm64e-clang-toolchain.tar.lzma && \
    mv linux-ios-arm64e-clang-toolchain.tar.lzma linux-ios-arm64e-clang-toolchain.tar.xz && \
    xz -d linux-ios-arm64e-clang-toolchain.tar.xz && \
    tar xf linux-ios-arm64e-clang-toolchain.tar && \
    rm -f linux-ios-arm64e-clang-toolchain.tar && \
    mkdir -p /opt/sdks && \
    cd /opt/sdks && \
    git clone --depth 1 https://github.com/xybp888/iOS-SDKs.git && \
    mkdir -p /opt/ios-arm64e-clang-toolchain/sdks && \
    ln -s /opt/sdks/iOS-SDKs/iPhoneOS12.1.2.sdk /opt/ios-arm64e-clang-toolchain/sdks/iPhoneOS.sdk && \
    ln -s /opt/ios-arm64e-clang-toolchain/bin/strip /usr/local/bin/cctools-strip && \
    mkdir -p /pongo

ENV PATH="/opt/ios-arm64e-clang-toolchain/bin:/pongo/scripts:${PATH}"
ENV OBF=no

CMD ["bash", "-c", "cd /pongo; make"]
