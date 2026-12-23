# The game's Discord Social SDK shim (see README.md).
#   cmake -S tools/discord-shim -B build-shim -DDISCORD_SDK=<the unzipped discord_social_sdk folder>
#   cmake --build build-shim --config Release
cmake_minimum_required(VERSION 3.16)
project(recomped_discord_shim C)
set(DISCORD_SDK "" CACHE PATH "the Discord Social SDK folder (has include/cdiscord.h)")
if(NOT EXISTS "${DISCORD_SDK}/include/cdiscord.h")
  message(FATAL_ERROR "set -DDISCORD_SDK to the Social SDK folder (include/cdiscord.h not found)")
endif()
find_library(DISCORD_PARTNER_SDK NAMES discord_partner_sdk
  PATHS "${DISCORD_SDK}/lib/release" "${DISCORD_SDK}/lib" "${DISCORD_SDK}/bin/release" NO_DEFAULT_PATH)
if(NOT DISCORD_PARTNER_SDK)
  message(FATAL_ERROR "discord_partner_sdk library not found under ${DISCORD_SDK}/lib")
endif()
add_library(recomped_discord_shim SHARED recomped_discord_shim.c)
target_include_directories(recomped_discord_shim PRIVATE "${DISCORD_SDK}/include")
target_link_libraries(recomped_discord_shim PRIVATE "${DISCORD_PARTNER_SDK}")
set_target_properties(recomped_discord_shim PROPERTIES C_VISIBILITY_PRESET hidden)
if(APPLE)
  set_target_properties(recomped_discord_shim PROPERTIES INSTALL_RPATH "@loader_path" BUILD_WITH_INSTALL_RPATH ON)
elseif(UNIX)
  set_target_properties(recomped_discord_shim PROPERTIES INSTALL_RPATH "$ORIGIN" BUILD_WITH_INSTALL_RPATH ON)
endif()
