# bgfx.cmake - bgfx building in cmake
# Written in 2017 by Joshua Brookover <joshua.al.brookover@gmail.com>
#
# To the extent possible under law, the author(s) have dedicated all copyright
# and related and neighboring rights to this software to the public domain
# worldwide. This software is distributed without any warranty.
#
# You should have received a copy of the CC0 Public Domain Dedication along with
# this software. If not, see <http://creativecommons.org/publicdomain/zero/1.0/>.

# Grab the shaderc source files
file(
	GLOB
	SHADERC_SOURCES #
	${BGFX_DIR}/tools/shaderc/*.cpp #
	${BGFX_DIR}/src/shader* #
)

add_library(common_shaderc INTERFACE)

target_link_libraries(
	common_shaderc
	INTERFACE bx
			bimg
			bgfx # link directly to bgfx because shaderc will cause problems with redefination
			glslang
			spirv-opt
			spirv-cross
			webgpu
			tint
)

target_include_directories(
    common_shaderc 
    INTERFACE ${BGFX_DIR}/tools/shaderc
)

target_include_directories(
	common_shaderc
	INTERFACE ${BGFX_DIR}/3rdparty/dawn
			${BGFX_DIR}/3rdparty/dawn/src
)

set(DXCOMPILER_RUNTIME)
if(UNIX
   AND NOT APPLE
   AND NOT EMSCRIPTEN
   AND NOT ANDROID
)
	target_include_directories(
		common_shaderc
		INTERFACE ${BGFX_DIR}/3rdparty/directx-headers/include/directx
				${BGFX_DIR}/3rdparty/directx-headers/include
				${BGFX_DIR}/3rdparty/directx-headers/include/wsl/stubs
	)
	set(DXCOMPILER_RUNTIME ${BGFX_DIR}/tools/bin/linux/libdxcompiler.so)
elseif(WIN32)
	set(DXCOMPILER_RUNTIME ${BGFX_DIR}/tools/bin/windows/dxcompiler.dll)
endif()

set_target_properties(
	common_shaderc PROPERTIES FOLDER "bgfx/tools" #
					   OUTPUT_NAME ${BGFX_TOOLS_PREFIX}shaderc #
)

if(ANDROID)
    target_link_libraries(common_shaderc PRIVATE log)
elseif(IOS)
    set_target_properties(common_shaderc PROPERTIES MACOSX_BUNDLE ON MACOSX_BUNDLE_GUI_IDENTIFIER shaderc)
endif()

add_library(shaderc-static STATIC ${SHADERC_SOURCES}) # this one is used for runtime shader compilation
add_executable(shaderc ${SHADERC_SOURCES})

target_link_libraries(shaderc-static PUBLIC common_shaderc)
target_link_libraries(shaderc PUBLIC common_shaderc)
target_compile_definitions(shaderc PRIVATE SHADERC_STANDALONE)

# shaderc is just linking directly to bgfx
# if(BGFX_AMALGAMATED)
# 	target_link_libraries(shaderc PRIVATE bgfx-shader)
# endif()

if(BGFX_INSTALL)
	install(TARGETS shaderc EXPORT "${TARGETS_EXPORT_NAME}" DESTINATION "${CMAKE_INSTALL_BINDIR}")
endif()

if(BGFX_BUILD_TOOLS_SHADER)
	add_library(bgfx::shaderc-static ALIAS shaderc-static)
	add_executable(bgfx::shaderc ALIAS shaderc)
	if(BGFX_CUSTOM_TARGETS)
        add_dependencies(bgfx-tools shaderc-static)
        add_dependencies(bgfx-tools shaderc)
	endif()
endif()

# DXIL compiler will be dynamically loaded at runtime - no need
# to link, just install the needed binaries alongside shaderc.exe
if(DXCOMPILER_RUNTIME)
	add_custom_command(
		TARGET shaderc POST_BUILD
		COMMAND ${CMAKE_COMMAND} -E copy_if_different ${DXCOMPILER_RUNTIME} $<TARGET_FILE_DIR:shaderc>
	)
	if(BGFX_INSTALL)
		install(FILES ${DXCOMPILER_RUNTIME} DESTINATION "${CMAKE_INSTALL_BINDIR}")
	endif()
endif()
