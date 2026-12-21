FROM --platform=linux/arm64 n4jm4/raspberry-pi-os:trixie

ENV DEBIAN_FRONTEND=noninteractive

# Install essential tools required by VS Code Server and basic development
RUN apt update && apt install -y -qq --no-install-recommends \
	build-essential ca-certificates ccache cmake curl git locales ninja-build python3 ruby ruby-dev sudo wget

RUN sed -i '/en_US.UTF-8/s/^# //g' /etc/locale.gen && locale-gen

ENV LANG=en_US.UTF-8 \
	LC_ALL=en_US.UTF-8

# Pre-install build-dependencies for Kodi
RUN apt install -y -qq --no-install-recommends \
	dpkg-dev fakeroot lsb-release libgbm-dev libinput-dev libxkbcommon-dev libdisplay-info-dev libgles2-mesa-dev libegl1-mesa-dev libdrm-dev libass-dev libcurl4-openssl-dev python3-dev libpython3-dev python3-pil libexiv2-dev libavcodec-dev libavfilter-dev libavformat-dev libavutil-dev libswresample-dev libswscale-dev libpostproc-dev libcdio-dev libcrossguid-dev libcurl4-openssl-dev libfstrcmp-dev libfreetype-dev libfribidi-dev libharfbuzz-dev libjpeg-dev liblzo2-dev libpcre2-dev libsqlite3-dev libssl-dev libtag1-dev libtinyxml-dev libtinyxml2-dev libudev-dev uuid-dev libxml2-dev libxslt1-dev rapidjson-dev uuid-dev zlib1g-dev default-jre gawk gperf nasm swig unzip zip libflatbuffers-dev flatbuffers-compiler libfmt-dev meson nlohmann-json3-dev libspdlog-dev binutils-gold wayland-protocols libwayland-dev waylandpp-dev libcec-dev libp8-platform-dev libsmbclient-dev libpipewire-0.3-dev libdbus-1-dev libbluetooth-dev bluez libmicrohttpd-dev libarchive-dev libde265-dev libheif-dev libbz2-dev libcdio++-dev libdvdnav-dev libgif-dev liblzo2-dev libwavpack-dev libpugixml-dev libzvbi-dev libdav1d-dev libopus-dev

# Relative paths in the SWIG tarball don't work with CMake's libarchive in Docker, so build it here (Or was it the symlinks on the Samba mount?):
# RUN cd /tmp && apt-get update && apt-get install -y --no-install-recommends automake \
# 	&& wget -q https://altushost-bul.dl.sourceforge.net/project/swig/swig/swig-4.5.1/swig-4.5.1.tar.gz \
# 	&& tar -xzf swig-4.5.1.tar.gz \
# 	&& cd swig-4.5.1 \
# 	&& ./autogen.sh \
# 	&& ./configure --prefix=/usr --disable-ccache CFLAGS="-O1" CXXFLAGS="-O1" \
# 	&& make -j4 \
# 	&& make install \
# 	&& cd /tmp && rm -rf swig-4.5.1 swig-4.5.1.tar.gz /var/lib/apt/lists/*

# Create a non-root 'pi' user with passwordless sudo
ARG USERNAME=pi
ARG USER_UID=1000
ARG USER_GID=$USER_UID

RUN groupadd --gid $USER_GID $USERNAME \
	&& useradd --uid $USER_UID --gid $USER_GID -m -s /bin/bash $USERNAME \
	&& echo "$USERNAME ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/$USERNAME \
	&& chmod 0440 /etc/sudoers.d/$USERNAME

USER $USERNAME
WORKDIR /workspaces
