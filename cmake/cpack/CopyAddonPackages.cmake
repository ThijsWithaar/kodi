if(NOT ADDON_PACKAGE_DIR OR NOT DESTINATION_DIR)
  message(FATAL_ERROR "ADDON_PACKAGE_DIR and DESTINATION_DIR must be set")
endif()

file(GLOB _addon_packages "${ADDON_PACKAGE_DIR}/*.deb")
if(NOT _addon_packages)
  message(FATAL_ERROR "No add-on Debian packages found in ${ADDON_PACKAGE_DIR}")
endif()

file(MAKE_DIRECTORY "${DESTINATION_DIR}")
file(COPY ${_addon_packages} DESTINATION "${DESTINATION_DIR}")
