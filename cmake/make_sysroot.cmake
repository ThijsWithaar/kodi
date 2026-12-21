# Prepares the sysroot and host build environment for cross-compilation
#
# Uses the dockerfile to collect all sysroot dependencies, then extracts that out into a folder

set(SYSROOT_DIR "${CMAKE_SOURCE_DIR}/build.sysroot-raspbian64-trixie")
set(HOST_BUILD_DIR "${CMAKE_SOURCE_DIR}/build.host")
set(SYSROOT_DOCKERFILE "${CMAKE_SOURCE_DIR}/.devcontainer/Dockerfile")
set(SYSROOT_HASH_FILE "${SYSROOT_DIR}/.dockerfile.sha512")

# Store hash of Dockerfile, to only re-generate when it changes
file(SHA512 "${SYSROOT_DOCKERFILE}" SYSROOT_DOCKERFILE_HASH)
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${SYSROOT_DOCKERFILE}")
set(REBUILD_SYSROOT TRUE)
if(EXISTS "${SYSROOT_HASH_FILE}")
	file(READ "${SYSROOT_HASH_FILE}" PREVIOUS_SYSROOT_DOCKERFILE_HASH)
	if(PREVIOUS_SYSROOT_DOCKERFILE_HASH STREQUAL SYSROOT_DOCKERFILE_HASH
			AND EXISTS "${SYSROOT_DIR}")
		set(REBUILD_SYSROOT FALSE)
	endif()
endif()

# Create sysroot from Dockerfile.
if(REBUILD_SYSROOT)
	message(STATUS "Generating sysroot from ${SYSROOT_DOCKERFILE}")
	file(REMOVE_RECURSE "${SYSROOT_DIR}")
	file(MAKE_DIRECTORY "${SYSROOT_DIR}")

	execute_process(
		COMMAND docker buildx build
			-f "${SYSROOT_DOCKERFILE}"
			-t kodi-sysroot:arm64
			--load "${CMAKE_SOURCE_DIR}"
		COMMAND_ERROR_IS_FATAL ANY)

	execute_process(
		COMMAND docker create kodi-sysroot:arm64
		OUTPUT_VARIABLE SYSROOT_CONTAINER_ID
		OUTPUT_STRIP_TRAILING_WHITESPACE
		COMMAND_ERROR_IS_FATAL ANY)

	set(SYSROOT_ARCHIVE "${CMAKE_BINARY_DIR}/kodi-sysroot-arm64.tar")
	execute_process(
		COMMAND docker export --output "${SYSROOT_ARCHIVE}" "${SYSROOT_CONTAINER_ID}"
		RESULT_VARIABLE SYSROOT_EXPORT_RESULT
		ERROR_VARIABLE SYSROOT_EXPORT_ERROR)
	execute_process(COMMAND docker rm "${SYSROOT_CONTAINER_ID}" COMMAND_ERROR_IS_FATAL ANY)
	if(NOT SYSROOT_EXPORT_RESULT EQUAL 0)
		message(FATAL_ERROR "Failed to export sysroot container: ${SYSROOT_EXPORT_ERROR}")
	endif()

	execute_process(
		COMMAND tar -xf "${SYSROOT_ARCHIVE}" -C "${SYSROOT_DIR}"
		COMMAND_ERROR_IS_FATAL ANY)
	file(REMOVE "${SYSROOT_ARCHIVE}")
	execute_process(
		COMMAND symlinks -cr "${SYSROOT_DIR}"
		COMMAND_ERROR_IS_FATAL ANY)
	file(WRITE "${SYSROOT_HASH_FILE}" "${SYSROOT_DOCKERFILE_HASH}")
endif()

# Define host compiler & it's arguments
file(MAKE_DIRECTORY "${HOST_BUILD_DIR}")
find_program(SYSROOT_HOST_C_COMPILER NAMES cc NO_CMAKE_FIND_ROOT_PATH REQUIRED)
find_program(SYSROOT_HOST_CXX_COMPILER NAMES c++ NO_CMAKE_FIND_ROOT_PATH REQUIRED)
set(HOST_BUILD_COMMAND "${CMAKE_COMMAND}" -E env
	--unset=CC --unset=CXX
	--unset=PKG_CONFIG_DIR --unset=PKG_CONFIG_LIBDIR --unset=PKG_CONFIG_SYSROOT_DIR
	"${CMAKE_COMMAND}")
set(HOST_COMPILER_ARGS
	"-DCMAKE_C_COMPILER=${SYSROOT_HOST_C_COMPILER}"
	"-DCMAKE_CXX_COMPILER=${SYSROOT_HOST_CXX_COMPILER}")

# Build and install Texturepacker for the host
execute_process(
	COMMAND ${HOST_BUILD_COMMAND}
		-S "${CMAKE_SOURCE_DIR}/tools/depends/native/TexturePacker/src"
		-B "${HOST_BUILD_DIR}/texturepacker"
		${HOST_COMPILER_ARGS}
		-DKODI_SOURCE_DIR=${CMAKE_SOURCE_DIR}
		"-DCMAKE_CXX_FLAGS=-DTARGET_POSIX -DTARGET_LINUX"
		-DCMAKE_INSTALL_PREFIX=${HOST_BUILD_DIR}
	COMMAND ${HOST_BUILD_COMMAND} --build "${HOST_BUILD_DIR}/texturepacker" --target install
	COMMAND_ERROR_IS_FATAL ANY)

# Build and install JsonSchemaBuilder
execute_process(
	COMMAND ${HOST_BUILD_COMMAND}
		-S "${CMAKE_SOURCE_DIR}/tools/depends/native/JsonSchemaBuilder/src"
		-B "${HOST_BUILD_DIR}/jsonschemabuilder"
		${HOST_COMPILER_ARGS}
		-DCMAKE_RUNTIME_OUTPUT_DIRECTORY=${HOST_BUILD_DIR}/bin
	COMMAND ${HOST_BUILD_COMMAND} --build "${HOST_BUILD_DIR}/jsonschemabuilder" --target JsonSchemaBuilder
	COMMAND_ERROR_IS_FATAL ANY)

# Get SWIG version
file(STRINGS "${CMAKE_SOURCE_DIR}/tools/depends/native/swig/SWIG-VERSION" SWIG_VERSION REGEX "^VERSION=")
string(REPLACE "VERSION=" "" SWIG_VERSION "${SWIG_VERSION}")
file(STRINGS "${CMAKE_SOURCE_DIR}/tools/depends/native/swig/SWIG-VERSION" SWIG_SHA512 REGEX "^SHA512=")
string(REPLACE "SHA512=" "" SWIG_SHA512 "${SWIG_SHA512}")

# Download and extract SWIG
set(SWIG_SOURCE_DIR "${HOST_BUILD_DIR}/swig-${SWIG_VERSION}-src")
if(NOT EXISTS "${SWIG_SOURCE_DIR}/CMakeLists.txt")
	set(SWIG_ARCHIVE "${HOST_BUILD_DIR}/swig-${SWIG_VERSION}.tar.gz")
	file(DOWNLOAD
		"https://mirrors.kodi.tv/build-deps/sources/swig-${SWIG_VERSION}.tar.gz"
		"${SWIG_ARCHIVE}"
		EXPECTED_HASH "SHA512=${SWIG_SHA512}")
	file(MAKE_DIRECTORY "${SWIG_SOURCE_DIR}")
	execute_process(
		COMMAND tar -xzf "${SWIG_ARCHIVE}" --strip-components=1 -C "${SWIG_SOURCE_DIR}"
		COMMAND_ERROR_IS_FATAL ANY)
endif()

# Compile and install SWIG
execute_process(
	COMMAND ${HOST_BUILD_COMMAND}
		-S "${SWIG_SOURCE_DIR}"
		-B "${HOST_BUILD_DIR}/swig-build"
		${HOST_COMPILER_ARGS}
		-DWITH_PCRE=ON
		-DCMAKE_INSTALL_PREFIX=${HOST_BUILD_DIR}
	COMMAND ${HOST_BUILD_COMMAND} --build "${HOST_BUILD_DIR}/swig-build" --target install
	COMMAND_ERROR_IS_FATAL ANY)
