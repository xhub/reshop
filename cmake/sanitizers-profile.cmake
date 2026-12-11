# From https://stackoverflow.com/questions/44320465/whats-the-proper-way-to-enable-addresssanitizer-in-cmake-that-works-in-xcode

# a multi-config generator (Visual Studio, Xcode, Ninja Multi-Config) never defines CMAKE_BUILD_TYPE
get_property(isMultiConfig GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if (NOT isMultiConfig AND NOT DEFINED CMAKE_BUILD_TYPE)
  return()
endif()

if (NOT "${CMAKE_C_COMPILER_FRONTEND_VARIANT}" MATCHES "GNU" AND NOT CMAKE_C_COMPILER_ID MATCHES "IntelLLVM")
   if (NOT isMultiConfig)  # no cache entry CMAKE_BUILD_TYPE with a multi-config generator
      set(genericBuildTypes Debug Release RelWithDebInfo MinSizeRel)
      set_property(CACHE CMAKE_BUILD_TYPE APPEND PROPERTY STRINGS "${genericBuildTypes}")
   endif()
   return()
endif()

SET(SANITIZER_PROFILES "Asan;AsanUBsan;Msan;UBsan;HwAsan;Tsan" CACHE STRING
  "All sanitizer profiles" FORCE)

if(isMultiConfig)
  foreach(profile IN LISTS SANITIZER_PROFILES)
    if(NOT profile IN_LIST CMAKE_CONFIGURATION_TYPES)
      list(APPEND CMAKE_CONFIGURATION_TYPES ${profile})
    endif()
    endforeach()
else()
   set(sanitizerBuildTypes Asan AsanUBsan Msan UBsan HwAsan Tsan Debug Release RelWithDebInfo MinSizeRel)
   set_property(CACHE CMAKE_BUILD_TYPE APPEND PROPERTY STRINGS "${sanitizerBuildTypes}")

endif()

if("x${CMAKE_C_COMPILER_FRONTEND_VARIANT}" STREQUAL "xMSVC")
  set(LIBSAN_SHARED_FLAGS "/Qoption,link,/force -v")

elseif(CMAKE_C_COMPILER_ID MATCHES "Clang" AND LINUX)
   execute_process (COMMAND ${CMAKE_C_COMPILER} --print-file-name libclang_rt.asan-x86_64.so
      OUTPUT_VARIABLE LIBCLANG_RT OUTPUT_STRIP_TRAILING_WHITESPACE)
   get_filename_component(LIBSAN_RPATH ${LIBCLANG_RT} DIRECTORY)
   SET(LIBSAN_SHARED_FLAGS "-shared-libsan -Wl,-rpath=${LIBSAN_RPATH}")

endif()

if("x${CMAKE_C_COMPILER_FRONTEND_VARIANT}" STREQUAL "xMSVC")
  set(ASAN_COMPILE_FLAGS "/fsanitize=address")
  set(ASAN_LINKER_FLAGS "/fsanitize=address")
else()
  set(ASAN_COMPILE_FLAGS "-fsanitize=address -fno-omit-frame-pointer -O1 -ggdb3")
  set(ASAN_LINKER_FLAGS "-fsanitize=address")
endif()


set(CMAKE_C_FLAGS_ASAN
  "${CMAKE_C_FLAGS_DEBUG} ${ASAN_COMPILE_FLAGS}" CACHE STRING
  "Flags used by the C compiler for Asan build type or configuration." FORCE)

set(CMAKE_CXX_FLAGS_ASAN
  "${CMAKE_CXX_FLAGS_DEBUG} ${ASAN_COMPILE_FLAGS}" CACHE STRING
  "Flags used by the C++ compiler for Asan build type or configuration." FORCE)

set(CMAKE_EXE_LINKER_FLAGS_ASAN
  "${CMAKE_SHARED_LINKER_FLAGS_DEBUG} ${ASAN_LINKER_FLAGS} ${LIBSAN_SHARED_FLAGS}" CACHE STRING
  "Linker flags to be used to create executables for Asan build type." FORCE)

set(CMAKE_SHARED_LINKER_FLAGS_ASAN
  "${CMAKE_SHARED_LINKER_FLAGS_DEBUG} ${ASAN_LINKER_FLAGS} ${LIBSAN_SHARED_FLAGS}" CACHE STRING
  "Linker lags to be used to create shared libraries for Asan build type." FORCE)

# -fsanitize=memory -fsanitize-memory-track-origins=2 -fno-omit-frame-pointer

set(CMAKE_C_FLAGS_MSAN
  "${CMAKE_C_FLAGS_DEBUG} -fsanitize=memory -fsanitize-memory-track-origins=2 -fno-omit-frame-pointer -O1 -ggdb3" CACHE STRING
  "Flags used by the C compiler for Msan build type or configuration." FORCE)

set(CMAKE_CXX_FLAGS_MSAN
  "${CMAKE_CXX_FLAGS_DEBUG} -fsanitize=memory -fsanitize-memory-track-origins=2 -fno-omit-frame-pointer -O1 -ggdb3" CACHE STRING
  "Flags used by the C++ compiler for Msan build type or configuration." FORCE)

set(CMAKE_EXE_LINKER_FLAGS_MSAN
  "${CMAKE_SHARED_LINKER_FLAGS_DEBUG} -fsanitize=memory -fsanitize-memory-track-origins=2 ${LIBSAN_SHARED_FLAGS}" CACHE STRING
  "Linker flags to be used to create executables for Msan build type." FORCE)

set(CMAKE_SHARED_LINKER_FLAGS_MSAN
  "${CMAKE_SHARED_LINKER_FLAGS_DEBUG} -fsanitize=memory -fsanitize-memory-track-origins=2 ${LIBSAN_SHARED_FLAGS}" CACHE STRING
  "Linker lags to be used to create shared libraries for Msan build type." FORCE)

# -fsanitize=undefined

IF(CMAKE_C_COMPILER_ID MATCHES "Clang")
   SET(UBSAN_FLAGS "-fsanitize=undefined,nullability,local-bounds,vptr")
ELSE()
   SET(UBSAN_FLAGS "-fsanitize=undefined,vptr")
ENDIF()

set(CMAKE_C_FLAGS_UBSAN
  "${CMAKE_C_FLAGS_DEBUG} ${UBSAN_FLAGS} -fno-omit-frame-pointer -O1 -ggdb3" CACHE STRING
  "Flags used by the C compiler for UBsan build type or configuration." FORCE)

set(CMAKE_CXX_FLAGS_UBSAN
  "${CMAKE_CXX_FLAGS_DEBUG} ${UBSAN_FLAGS} -fno-omit-frame-pointer -O1 -ggdb3" CACHE STRING
  "Flags used by the C++ compiler for UBsan build type or configuration." FORCE)

set(CMAKE_EXE_LINKER_FLAGS_UBSAN
  "${CMAKE_SHARED_LINKER_FLAGS_DEBUG} ${UBSAN_FLAGS} ${LIBSAN_SHARED_FLAGS}" CACHE STRING
  "Linker flags to be used to create executables for UBsan build type." FORCE)

set(CMAKE_SHARED_LINKER_FLAGS_UBSAN
  "${CMAKE_SHARED_LINKER_FLAGS_DEBUG} ${UBSAN_FLAGS} ${LIBSAN_SHARED_FLAGS}" CACHE STRING
  "Linker lags to be used to create shared libraries for UBsan build type." FORCE)

# HWASAN

set(CMAKE_C_FLAGS_HWASAN
  "${CMAKE_C_FLAGS_DEBUG} -fsanitize=hwaddress -fno-omit-frame-pointer -O1 -ggdb3" CACHE STRING
  "Flags used by the C compiler for HwAsan build type or configuration." FORCE)

set(CMAKE_CXX_FLAGS_HWASAN
  "${CMAKE_CXX_FLAGS_DEBUG} -fsanitize=hwaddress -fno-omit-frame-pointer -O1 -ggdb3" CACHE STRING
  "Flags used by the C++ compiler for HwAsan build type or configuration." FORCE)

set(CMAKE_EXE_LINKER_FLAGS_HWASAN
  "${CMAKE_SHARED_LINKER_FLAGS_DEBUG} -fsanitize=hwaddress ${LIBSAN_SHARED_FLAGS}" CACHE STRING
  "Linker flags to be used to create executables for HwAsan build type." FORCE)

set(CMAKE_SHARED_LINKER_FLAGS_HWASAN
  "${CMAKE_SHARED_LINKER_FLAGS_DEBUG} -fsanitize=hwaddress ${LIBSAN_SHARED_FLAGS}" CACHE STRING
  "Linker lags to be used to create shared libraries for HwAsan build type." FORCE)

# ASAN + USBSAN

IF(CMAKE_C_COMPILER_ID MATCHES "Clang")
   # local-bounds does not make sense as we already use Asan
   SET(ASANUBSAN_FLAGS "-fsanitize=address,undefined,nullability,vptr")
ELSE()
   SET(ASANUBSAN_FLAGS "-fsanitize=address,undefined,vptr")
ENDIF()

set(CMAKE_C_FLAGS_ASANUBSAN
  "${CMAKE_C_FLAGS_DEBUG} ${ASANUBSAN_FLAGS} -fno-omit-frame-pointer -O1 -ggdb3" CACHE STRING
  "Flags used by the C compiler for Asan+UBsan build type or configuration." FORCE)

set(CMAKE_CXX_FLAGS_ASANUBSAN
  "${CMAKE_CXX_FLAGS_DEBUG} ${ASANUBSAN_FLAGS} -fno-omit-frame-pointer -O1 -ggdb3" CACHE STRING
  "Flags used by the C++ compiler for Asan+UBsan build type or configuration." FORCE)

set(CMAKE_EXE_LINKER_FLAGS_ASANUBSAN
  "${CMAKE_SHARED_LINKER_FLAGS_DEBUG} ${LIBSAN_SHARED_FLAGS} ${ASANUBSAN_FLAGS}" CACHE STRING
  "Linker flags to be used to create executables for Asan+UBsan build type." FORCE)

set(CMAKE_SHARED_LINKER_FLAGS_ASANUBSAN
  "${CMAKE_SHARED_LINKER_FLAGS_DEBUG}  ${LIBSAN_SHARED_FLAGS} ${ASANUBSAN_FLAGS}" CACHE STRING
  "Linker lags to be used to create shared libraries for Asan+UBsan build type." FORCE)


# TSAN

IF(CMAKE_C_COMPILER_ID MATCHES "Clang")
   # local-bounds does not make sense as we already use Tsan
   SET(TSAN_FLAGS "-fsanitize=thread")
ELSE()
   SET(TSAN_FLAGS "-fsanitize=thread")
ENDIF()

set(CMAKE_C_FLAGS_TSAN
  "${CMAKE_C_FLAGS_DEBUG} ${TSAN_FLAGS} -fno-omit-frame-pointer -O1 -ggdb3" CACHE STRING
  "Flags used by the C compiler for Tsan build type or configuration." FORCE)

set(CMAKE_CXX_FLAGS_TSAN
  "${CMAKE_CXX_FLAGS_DEBUG} ${TSAN_FLAGS} -fno-omit-frame-pointer -O1 -ggdb3" CACHE STRING
  "Flags used by the C++ compiler for Tsan build type or configuration." FORCE)

set(CMAKE_EXE_LINKER_FLAGS_TSAN
  "${CMAKE_SHARED_LINKER_FLAGS_DEBUG} ${LIBSAN_SHARED_FLAGS} ${TSAN_FLAGS}" CACHE STRING
  "Linker flags to be used to create executables for Tsan build type." FORCE)

set(CMAKE_SHARED_LINKER_FLAGS_TSAN
  "${CMAKE_SHARED_LINKER_FLAGS_DEBUG}  ${LIBSAN_SHARED_FLAGS} ${TSAN_FLAGS}" CACHE STRING
  "Linker lags to be used to create shared libraries for Tsan build type." FORCE)


