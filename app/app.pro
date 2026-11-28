QT += core quick network quickcontrols2 svg
CONFIG += c++17

unix:!macx {
    TARGET = lavartemis
} else {
    # On macOS, this is the name displayed in the global menu bar
    TARGET = LavArtemis
}

include(../globaldefs.pri)

# Precompile QML files to avoid writing qmlcache on portable versions.
# Since this binds the app against the Qt runtime version, we will only
# do this for Windows and Mac (when disable-prebuilts is not defined),
# since they always ship with the matching build of the Qt runtime.
!disable-prebuilts {
    win32|macx {
        CONFIG(release, debug|release) {
            CONFIG += qtquickcompiler
        }
    }
}

TEMPLATE = app

# The following define makes your compiler emit warnings if you use
# any feature of Qt which has been marked as deprecated (the exact warnings
# depend on your compiler). Please consult the documentation of the
# deprecated API in order to know how to port your code away from it.
DEFINES += QT_DEPRECATED_WARNINGS

# You can also make your code fail to compile if you use deprecated APIs.
# In order to do so, uncomment the following line.
# You can also select to disable deprecated APIs only up to a certain version of Qt.
DEFINES += QT_DISABLE_DEPRECATED_BEFORE=0x060000    # disables all the APIs deprecated before Qt 6.0.0

win32 {
    !exists($$PWD/../libs/windows) {
        error("Missing dependencies. Please run 'powershell .\setup-deps.ps1' to fetch prebuilt libraries.")
    }

    contains(QT_ARCH, x86_64) {
        LIBS += -L$$PWD/../libs/windows/lib/x64
        INCLUDEPATH += $$PWD/../libs/windows/include/x64 $$PWD/../libs/windows/include/x64/SDL2
    }
    contains(QT_ARCH, arm64) {
        LIBS += -L$$PWD/../libs/windows/lib/arm64
        INCLUDEPATH += $$PWD/../libs/windows/include/arm64 $$PWD/../libs/windows/include/arm64/SDL2
    }

    INCLUDEPATH += $$PWD/../libs/windows/include
    # dcomp: VRR composition presenter (d3d11composition.cpp)
    LIBS += dcomp.lib advapi32.lib shell32.lib ws2_32.lib winmm.lib dxva2.lib ole32.lib gdi32.lib user32.lib d3d9.lib dwmapi.lib uxtheme.lib dbghelp.lib
}
macx:!disable-prebuilts {
    !exists($$PWD/../libs/mac) {
        error("Missing dependencies. Please run 'python3 setup-deps.py' to fetch prebuilt libraries.")
    }

    INCLUDEPATH += $$PWD/../libs/mac/include $$PWD/../libs/mac/include/SDL2
    LIBS += -L$$PWD/../libs/mac/lib
}

unix:if(!macx|disable-prebuilts) {
    CONFIG += link_pkgconfig
    PKGCONFIG += openssl sdl2 SDL2_ttf

    # We have our own optimized libopus.a for Steam Link
    if(!config_SL|disable-prebuilts) {
        PKGCONFIG += opus
    }

    !disable-ffmpeg {
        packagesExist(libavcodec) {
            PKGCONFIG += libavcodec libavutil libswscale libavformat
            CONFIG += ffmpeg

            !disable-libva {
                packagesExist(libva) {
                    !disable-x11 {
                        packagesExist(libva-x11) {
                            CONFIG += libva-x11
                        }
                    }
                    !disable-wayland {
                        packagesExist(libva-wayland) {
                            CONFIG += libva-wayland
                        }
                    }
                    !disable-libdrm {
                        packagesExist(libva-drm) {
                            CONFIG += libva-drm
                        }
                    }
                    CONFIG += libva
                }
            }

            !disable-libvdpau {
                packagesExist(vdpau) {
                    CONFIG += libvdpau
                }
            }

            !disable-mmal {
                packagesExist(mmal) {
                    PKGCONFIG += mmal
                    CONFIG += mmal
                }
            }

            !disable-libdrm {
                packagesExist(libdrm) {
                    PKGCONFIG += libdrm
                    CONFIG += libdrm
                }
            }

            # Disabled by default due to reliability issues. See #1314.
            # CUDA interop is superseded by VDPAU and Vulkan Video.
            enable-cuda {
                packagesExist(ffnvcodec) {
                    PKGCONFIG += ffnvcodec
                    CONFIG += cuda
                }
            }

            !disable-libplacebo {
                packagesExist(libplacebo) {
                    PKGCONFIG += libplacebo
                    CONFIG += libplacebo
                }
            }
        }

        !disable-wayland {
            packagesExist(wayland-client) {
                CONFIG += wayland
                PKGCONFIG += wayland-client
            }
        }

        !disable-x11 {
            packagesExist(x11) {
                DEFINES += HAS_X11
                PKGCONFIG += x11
            }
        }
    }
}
win32 {
    LIBS += -llibssl -llibcrypto -lSDL2 -lSDL2_ttf -lavcodec -lavutil -lswscale -lopus -ldxgi -ld3d11 -llibplacebo
    CONFIG += ffmpeg libplacebo
}
# Discord Rich Presence was removed from LavArtemis (settings triage, 2026-11-23): no
# discord-rpc config, so HAVE_DISCORD stays undefined and RichPresenceManager does nothing.
macx {
    !disable-prebuilts {
        LIBS += -lssl.3 -lcrypto.3 -lavcodec.63 -lavutil.61 -lswscale.10 -lopus.0 -lSDL2 -lSDL2_ttf -lplacebo
        CONFIG += libplacebo
    }

    LIBS += -lobjc -framework VideoToolbox -framework AVFoundation -framework CoreVideo -framework CoreGraphics -framework CoreMedia -framework AppKit -framework Metal -framework QuartzCore
    CONFIG += ffmpeg
}

SOURCES += \
    backend/nvaddress.cpp \
    backend/nvapp.cpp \
    cli/pair.cpp \
    cli/artlink.cpp \
    main.cpp \
    backend/computerseeker.cpp \
    backend/identitymanager.cpp \
    backend/nvcomputer.cpp \
    backend/nvhttp.cpp \
    backend/nvpairingmanager.cpp \
    backend/computermanager.cpp \
    backend/boxartmanager.cpp \
    backend/richpresencemanager.cpp \
    cli/commandlineparser.cpp \
    cli/listapps.cpp \
    cli/quitstream.cpp \
    cli/startstream.cpp \
    settings/compatfetcher.cpp \
    settings/mappingfetcher.cpp \
    settings/streamingpreferences.cpp \
    streaming/input/abstouch.cpp \
    streaming/input/gamepad.cpp \
    streaming/input/input.cpp \
    streaming/input/keyboard.cpp \
    streaming/input/mouse.cpp \
    streaming/input/reltouch.cpp \
    streaming/session.cpp \
    streaming/audio/audio.cpp \
    streaming/audio/renderers/sdlaud.cpp \
    streaming/audio/micstreamer.cpp \
    gui/computermodel.cpp \
    gui/appmodel.cpp \
    gui/appkindmodel.cpp \
    streaming/bandwidth.cpp \
    streaming/streamutils.cpp \
    streaming/panzoom.cpp \
    streaming/displaylayout.cpp \
    backend/autoupdatechecker.cpp \
    backend/updaterules.cpp \
    path.cpp \
    settings/mappingmanager.cpp \
    settings/mappingmanagersettings.cpp \
    gui/sdlgamepadkeynavigation.cpp \
    gui/sdlgamepadmapper.cpp \
    streaming/video/overlaymanager.cpp \
    streaming/video/pacingstats.cpp \
    streaming/vrrratepolicy.cpp \
    diagnostics/diagnosticcapture.cpp \
    diagnostics/diagnosticzip.cpp \
    diagnostics/vrrdiagnostics.cpp \
    diagnostics/gputrace.cpp \
    backend/systemproperties.cpp \
    backend/clipboardmanager.cpp \
    backend/servercommandmanager.cpp \
    backend/serverpermissions.cpp \
    backend/quickmenumanager.cpp \
    backend/hostdisplayfit.cpp \
    backend/playtimetext.cpp \
    backend/librarycounttext.cpp \
    backend/keymacromanager.cpp \
    backend/benchmark/benchmarktypes.cpp \
    backend/benchmark/benchmarkscoring.cpp \
    backend/benchmark/benchmarkplanner.cpp \
    backend/benchmark/benchmarknotes.cpp \
    backend/benchmark/benchmarkreport.cpp \
    backend/benchmark/benchmarkrunner.cpp \
    backend/otppairingmanager.cpp \
    settings/artemissettings.cpp \
    settings/channelmigration.cpp \
    settings/settingspaths.cpp \
    settings/profilemanager.cpp \
    wm.cpp

HEADERS += \
    SDL_compat.h \
    backend/nvaddress.h \
    backend/nvapp.h \
    cli/pair.h \
    cli/artlink.h \
    settings/compatfetcher.h \
    settings/mappingfetcher.h \
    utils.h \
    backend/computerseeker.h \
    backend/identitymanager.h \
    backend/nvcomputer.h \
    backend/nvhttp.h \
    backend/nvpairingmanager.h \
    backend/computermanager.h \
    backend/boxartmanager.h \
    backend/richpresencemanager.h \
    cli/commandlineparser.h \
    cli/listapps.h \
    cli/quitstream.h \
    cli/startstream.h \
    settings/streamingpreferences.h \
    streaming/input/input.h \
    streaming/session.h \
    streaming/audio/renderers/renderer.h \
    streaming/audio/renderers/sdl.h \
    streaming/audio/micstreamer.h \
    gui/computermodel.h \
    gui/appmodel.h \
    gui/appkindmodel.h \
    streaming/video/decoder.h \
    streaming/bandwidth.h \
    streaming/streamutils.h \
    streaming/panzoom.h \
    streaming/displaylayout.h \
    backend/autoupdatechecker.h \
    backend/updaterules.h \
    path.h \
    settings/mappingmanager.h \
    gui/sdlgamepadkeynavigation.h \
    gui/sdlgamepadmapper.h \
    streaming/video/overlaymanager.h \
    streaming/video/pacingstats.h \
    streaming/vrrratepolicy.h \
    streaming/video/clientpacingwarning.h \
    streaming/video/incomingframetiming.h \
    streaming/video/vrrrenderpolicy.h \
    windowsvblankvirtualization.h \
    diagnostics/diagnosticcapture.h \
    diagnostics/diagnosticzip.h \
    diagnostics/vrrdiagnostics.h \
    diagnostics/gputrace.h \
    backend/systemproperties.h \
    backend/clipboardmanager.h \
    backend/servercommandmanager.h \
    backend/serverpermissions.h \
    backend/quickmenumanager.h \
    backend/hostdisplayfit.h \
    backend/playtimetext.h \
    backend/librarycounttext.h \
    backend/keymacromanager.h \
    backend/benchmark/presenthistogram.h \
    backend/benchmark/benchmarktypes.h \
    backend/benchmark/benchmarkscoring.h \
    backend/benchmark/benchmarkplanner.h \
    backend/benchmark/benchmarknotes.h \
    backend/benchmark/benchmarkreport.h \
    backend/benchmark/benchmarkrunner.h \
    backend/otppairingmanager.h \
    settings/artemissettings.h \
    settings/channelmigration.h \
    settings/settingspaths.h \
    settings/profilemanager.h

# Platform-specific renderers and decoders
ffmpeg {
    message(FFmpeg decoder selected)

    DEFINES += HAVE_FFMPEG
    SOURCES += \
        streaming/video/ffmpeg.cpp \
        streaming/video/ffmpeg-renderers/genhwaccel.cpp \
        streaming/video/ffmpeg-renderers/sdlvid.cpp \
        streaming/video/ffmpeg-renderers/swframemapper.cpp \
        streaming/video/ffmpeg-renderers/pacer/pacer.cpp \
        streaming/video/ffmpeg-renderers/pacer/vrrpacingworker.cpp \
        streaming/video/ffmpeg-renderers/pacer/vrr/profile.cpp \
        streaming/video/ffmpeg-renderers/pacer/vrr/vrrtimingcontroller.cpp \
        streaming/video/ffmpeg-renderers/pacer/vrr/vrrtargetwaiter.cpp

    HEADERS += \
        streaming/video/ffmpeg.h \
        streaming/video/ffmpeg-renderers/renderer.h \
        streaming/video/ffmpeg-renderers/genhwaccel.h \
        streaming/video/ffmpeg-renderers/sdlvid.h \
        streaming/video/ffmpeg-renderers/swframemapper.h \
        streaming/video/ffmpeg-renderers/pacer/pacer.h \
        streaming/video/ffmpeg-renderers/pacer/pacertelemetry.h \
        streaming/video/ffmpeg-renderers/pacer/vrrpacingworker.h \
        streaming/video/ffmpeg-renderers/ivrrframepresenter.h \
        streaming/video/ffmpeg-renderers/vrrpreparedframe.h \
        streaming/video/ffmpeg-renderers/presentationclock.h \
        $$files(streaming/video/ffmpeg-renderers/pacer/vrr/*.h)
}
libva {
    message(VAAPI renderer selected)

    PKGCONFIG += libva
    DEFINES += HAVE_LIBVA
    SOURCES += streaming/video/ffmpeg-renderers/vaapi.cpp
    HEADERS += streaming/video/ffmpeg-renderers/vaapi.h
}
libva-x11 {
    message(VAAPI X11 support enabled)

    PKGCONFIG += libva-x11
    DEFINES += HAVE_LIBVA_X11
}
libva-wayland {
    message(VAAPI Wayland support enabled)

    PKGCONFIG += libva-wayland
    DEFINES += HAVE_LIBVA_WAYLAND
}
libva-drm {
    message(VAAPI DRM support enabled)

    PKGCONFIG += libva-drm
    DEFINES += HAVE_LIBVA_DRM
}
libvdpau {
    message(VDPAU renderer selected)

    DEFINES += HAVE_LIBVDPAU
    SOURCES += streaming/video/ffmpeg-renderers/vdpau.cpp
    HEADERS += streaming/video/ffmpeg-renderers/vdpau.h
}
mmal {
    message(MMAL renderer selected)

    DEFINES += HAVE_MMAL
    SOURCES += streaming/video/ffmpeg-renderers/mmal.cpp
    HEADERS += streaming/video/ffmpeg-renderers/mmal.h

    # We suppress EGL usage when MMAL is available because MMAL has
    # significantly better performance than EGL on the Pi. Setting
    # this option allows EGL usage even if built with MMAL support.
    #
    # It is highly recommended to also build with 'gpuslow' to avoid
    # EGL being preferred if direct DRM rendering is available.
    allow-egl-with-mmal {
        message(Allowing EGL usage with MMAL enabled)

        DEFINES += ALLOW_EGL_WITH_MMAL
    }
}
libdrm {
    message(DRM renderer selected)

    DEFINES += HAVE_DRM
    SOURCES += streaming/video/ffmpeg-renderers/drm.cpp
    HEADERS += streaming/video/ffmpeg-renderers/drm.h

    linux {
        !disable-masterhooks {
            message(Master hooks enabled)
            DEFINES += HAVE_DRM_MASTER_HOOKS
            SOURCES += masterhook.c masterhook_internal.c
            LIBS += -ldl -pthread
        }
    }
}
cuda {
    message(CUDA support enabled)

    DEFINES += HAVE_CUDA
    SOURCES += streaming/video/ffmpeg-renderers/cuda.cpp
    HEADERS += streaming/video/ffmpeg-renderers/cuda.h

    # ffnvcodec uses libdl in cuda_load_functions()/cuda_free_functions()
    LIBS += -ldl
}
libplacebo {
    message(Vulkan support enabled via libplacebo)

    DEFINES += HAVE_LIBPLACEBO_VULKAN
    SOURCES += \
        streaming/video/ffmpeg-renderers/plvk.cpp \
        streaming/video/ffmpeg-renderers/plvk_c.c
    HEADERS += \
        streaming/video/ffmpeg-renderers/plvk.h

    macx {
        SOURCES += streaming/video/ffmpeg-renderers/plvk_objc.mm
    }
}
config_EGL {
    message(EGL renderer selected)

    CONFIG += egl
    DEFINES += HAVE_EGL
    SOURCES += \
        streaming/video/ffmpeg-renderers/eglvid.cpp \
        streaming/video/ffmpeg-renderers/egl_extensions.cpp \
        streaming/video/ffmpeg-renderers/eglimagefactory.cpp
    HEADERS += \
        streaming/video/ffmpeg-renderers/eglvid.h \
        streaming/video/ffmpeg-renderers/eglimagefactory.h
}
config_SL {
    message(Steam Link build configuration selected)

    !disable-prebuilts {
        # Link against our NEON-optimized libopus build
        LIBS += -L$$PWD/../libs/steamlink/lib
        INCLUDEPATH += $$PWD/../libs/steamlink/include
        LIBS += -lopus -larmasm -lNE10
    }

    DEFINES += EMBEDDED_BUILD STEAM_LINK HAVE_SLVIDEO HAVE_SLAUDIO
    LIBS += -lSLVideo -lSLAudio

    SOURCES += \
        streaming/video/slvid.cpp \
        streaming/audio/renderers/slaud.cpp
    HEADERS += \
        streaming/video/slvid.h \
        streaming/audio/renderers/slaud.h
}
win32 {
    HEADERS += streaming/video/ffmpeg-renderers/dxutil.h
}
win32:!winrt {
    message(DXVA2 and D3D11VA renderers selected)

    SOURCES += \
        streaming/video/ffmpeg-renderers/dxva2.cpp \
        streaming/video/ffmpeg-renderers/d3d11va.cpp \
        streaming/video/ffmpeg-renderers/d3d11pyrowave.cpp \
        streaming/video/ffmpeg-renderers/d3d11composition.cpp \
        streaming/video/ffmpeg-renderers/pacer/dxvsyncsource.cpp

    HEADERS += \
        streaming/video/ffmpeg-renderers/dxva2.h \
        streaming/video/ffmpeg-renderers/d3d11va.h \
        streaming/video/ffmpeg-renderers/d3d11pyrowave.h \
        streaming/video/pyrowave/pyrowavesurfaces.h \
        streaming/video/ffmpeg-renderers/d3d11composition.h \
        streaming/video/ffmpeg-renderers/d3d11fencewait.h \
        streaming/video/ffmpeg-renderers/d3d11bindpolicy.h \
        streaming/video/ffmpeg-renderers/dxgipresent.h \
        streaming/video/ffmpeg-renderers/pacer/dxvsyncsource.h
}
macx {
    message(VideoToolbox renderer selected)

    SOURCES += \
        streaming/video/ffmpeg-renderers/vt_base.mm \
        streaming/video/ffmpeg-renderers/vt_avsamplelayer.mm \
        streaming/video/ffmpeg-renderers/vt_metal.mm

    HEADERS += \
        streaming/video/ffmpeg-renderers/vt.h
}
discord-rpc {
    message(Discord integration enabled)

    LIBS += -ldiscord-rpc
    DEFINES += HAVE_DISCORD
}
embedded {
    message(Embedded build)

    DEFINES += EMBEDDED_BUILD
}
glslow {
    message(GL slow build)

    DEFINES += GL_IS_SLOW
}
# PyroWave decoding runs on Vulkan (pyrowave/pyrowave.pro, built from the
# Lavagnou/pyrowave submodule). Windows shares D3D11 surfaces; Linux presents
# the decoded planes through the libplacebo Vulkan renderer. The condition must
# match the one that adds the pyrowave subdir in lavartemis.pro.
win32:!winrt:contains(QT_ARCH, x86_64):!disable-pyrowave {
    message(PyroWave decoder enabled)
    CONFIG += pyrowave
}
linux:contains(QT_ARCH, x86_64):!disable-pyrowave:contains(CONFIG, libplacebo) {
    message(PyroWave decoder enabled)
    CONFIG += pyrowave
}
# The framing parser, the calibrator and the network buffer checker are built
# everywhere: the decoder interface uses the framing types, and without
# HAVE_PYROWAVE the calibrator reports that local decoding is unavailable.
SOURCES += \
    streaming/video/pyrowave/pyrowaveframing.cpp \
    streaming/video/pyrowave/pyrowavecalibrator.cpp \
    backend/networkbuffers.cpp
HEADERS += \
    streaming/video/pyrowave/pyrowaveframing.h \
    streaming/video/pyrowave/pyrowavecalibrator.h \
    streaming/video/pyrowave/pyrowavebitrate.h \
    backend/networkbuffers.h
win32: LIBS += -liphlpapi -lshell32 -ladvapi32
pyrowave {
    DEFINES += HAVE_PYROWAVE

    SOURCES += \
        streaming/video/pyrowave/pyrowavedecoder.cpp
    HEADERS += \
        streaming/video/pyrowave/pyrowavedecoder.h \
        streaming/video/pyrowave/pyrowavesurfaces.h
    linux {
        SOURCES += streaming/video/pyrowave/pyrowaveplacebo.cpp
        HEADERS += streaming/video/pyrowave/pyrowaveplacebo.h
    }

    # Only pyrowave.h (and, on Windows, the Vulkan headers it was built
    # against) come from the submodule
    INCLUDEPATH += $$PWD/../pyrowave/pyrowave
    win32: INCLUDEPATH += $$PWD/../pyrowave/pyrowave/Granite/third_party/khronos/vulkan-headers/include

    win32:CONFIG(release, debug|release): LIBS += -L$$OUT_PWD/../pyrowave/release/ -lpyrowave
    else:win32:CONFIG(debug, debug|release): LIBS += -L$$OUT_PWD/../pyrowave/debug/ -lpyrowave
    else:unix: LIBS += -L$$OUT_PWD/../pyrowave/ -lpyrowave
    win32: LIBS += -luser32
}

vkslow {
    message(Vulkan slow build)

    DEFINES += VULKAN_IS_SLOW
}
gpuslow {
    message(GPU slow build)

    DEFINES += GL_IS_SLOW VULKAN_IS_SLOW
}
wayland {
    message(Wayland extensions enabled)

    DEFINES += HAS_WAYLAND
    SOURCES += streaming/video/ffmpeg-renderers/pacer/waylandvsyncsource.cpp
    HEADERS += streaming/video/ffmpeg-renderers/pacer/waylandvsyncsource.h
}

RESOURCES += \
    resources.qrc \
    qml.qrc

TRANSLATIONS += \
    languages/qml_zh_CN.ts \
    languages/qml_de.ts \
    languages/qml_fr.ts \
    languages/qml_nb_NO.ts \
    languages/qml_ru.ts \
    languages/qml_es.ts \
    languages/qml_ja.ts \
    languages/qml_vi.ts \
    languages/qml_th.ts \
    languages/qml_ko.ts \
    languages/qml_hu.ts \
    languages/qml_nl.ts \
    languages/qml_sv.ts \
    languages/qml_tr.ts \
    languages/qml_uk.ts \
    languages/qml_zh_TW.ts \
    languages/qml_el.ts \
    languages/qml_hi.ts \
    languages/qml_it.ts \
    languages/qml_pt.ts \
    languages/qml_pt_BR.ts \
    languages/qml_pl.ts \
    languages/qml_cs.ts \
    languages/qml_he.ts \
    languages/qml_ckb.ts \
    languages/qml_lt.ts \
    languages/qml_et.ts \
    languages/qml_bg.ts \
    languages/qml_eo.ts \
    languages/qml_ta.ts

# Additional import path used to resolve QML modules in Qt Creator's code model
QML_IMPORT_PATH =

# Additional import path used to resolve QML modules just for Qt Quick Designer
QML_DESIGNER_IMPORT_PATH =

win32:CONFIG(release, debug|release): LIBS += -L$$OUT_PWD/../moonlight-common-c/release/ -lmoonlight-common-c
else:win32:CONFIG(debug, debug|release): LIBS += -L$$OUT_PWD/../moonlight-common-c/debug/ -lmoonlight-common-c
else:unix: LIBS += -L$$OUT_PWD/../moonlight-common-c/ -lmoonlight-common-c

INCLUDEPATH += $$PWD/../moonlight-common-c/moonlight-common-c/src
DEPENDPATH += $$PWD/../moonlight-common-c/moonlight-common-c/src

win32:CONFIG(release, debug|release): LIBS += -L$$OUT_PWD/../qmdnsengine/release/ -lqmdnsengine
else:win32:CONFIG(debug, debug|release): LIBS += -L$$OUT_PWD/../qmdnsengine/debug/ -lqmdnsengine
else:unix: LIBS += -L$$OUT_PWD/../qmdnsengine/ -lqmdnsengine

INCLUDEPATH += $$PWD/../qmdnsengine/qmdnsengine/src/include $$PWD/../qmdnsengine
DEPENDPATH += $$PWD/../qmdnsengine/qmdnsengine/src/include $$PWD/../qmdnsengine

win32:CONFIG(release, debug|release): LIBS += -L$$OUT_PWD/../h264bitstream/release/ -lh264bitstream
else:win32:CONFIG(debug, debug|release): LIBS += -L$$OUT_PWD/../h264bitstream/debug/ -lh264bitstream
else:unix: LIBS += -L$$OUT_PWD/../h264bitstream/ -lh264bitstream

INCLUDEPATH += $$PWD/../h264bitstream
DEPENDPATH += $$PWD/../h264bitstream

!winrt {
    win32:CONFIG(release, debug|release): LIBS += -L$$OUT_PWD/../AntiHooking/release/ -lAntiHooking
    else:win32:CONFIG(debug, debug|release): LIBS += -L$$OUT_PWD/../AntiHooking/debug/ -lAntiHooking

    INCLUDEPATH += $$PWD/../AntiHooking
    DEPENDPATH += $$PWD/../AntiHooking
}

unix:!macx: {
    isEmpty(PREFIX) {
        PREFIX = /usr/local
    }
    isEmpty(BINDIR) {
        BINDIR = bin
    }
    isEmpty(DATADIR) {
        DATADIR = share
    }

    target.path = $$PREFIX/$$BINDIR/

    desktop.files = deploy/linux/com.lavartemis.LavArtemis.desktop
    desktop.path = $$PREFIX/$$DATADIR/applications/

    icons.files = res/lavartemis.svg
    icons.path = $$PREFIX/$$DATADIR/icons/hicolor/scalable/apps/

    appstream.files = deploy/linux/com.lavartemis.LavArtemis.appdata.xml
    appstream.path = $$PREFIX/$$DATADIR/metainfo/

    # Declares the .art launcher file type. The art:// scheme needs no entry
    # here, it is claimed by x-scheme-handler/art in the .desktop file.
    mime.files = deploy/linux/com.lavartemis.LavArtemis.xml
    mime.path = $$PREFIX/$$DATADIR/mime/packages/

    INSTALLS += target desktop icons appstream mime
}
win32 {
    RC_ICONS = lavartemis.ico
    QMAKE_TARGET_COMPANY = LavArtemis
    QMAKE_TARGET_DESCRIPTION = LavArtemis Game Streaming Client
    QMAKE_TARGET_PRODUCT = LavArtemis

    CONFIG -= embed_manifest_exe
    QMAKE_LFLAGS += /MANIFEST:embed /MANIFESTINPUT:$${PWD}/LavArtemis.exe.manifest
}
macx {
    # Create Info.plist in object dir with the correct version string
    system(cp $$PWD/Info.plist $$OUT_PWD/Info.plist)
    system(sed -i -e 's/VERSION/$$cat(version.txt)/g' $$OUT_PWD/Info.plist)

    QMAKE_INFO_PLIST = $$OUT_PWD/Info.plist

    APP_BUNDLE_RESOURCES.files = lavartemis.icns
    APP_BUNDLE_RESOURCES.path = Contents/Resources

    APP_BUNDLE_PLIST.files = $$OUT_PWD/Info.plist
    APP_BUNDLE_PLIST.path = Contents

    QMAKE_BUNDLE_DATA += APP_BUNDLE_RESOURCES APP_BUNDLE_PLIST

    !disable-prebuilts {
        APP_BUNDLE_FRAMEWORKS.files = $$files(../libs/mac/Frameworks/*.framework, true) $$files(../libs/mac/lib/*.dylib, true)
        APP_BUNDLE_FRAMEWORKS.path = Contents/Frameworks

        QMAKE_BUNDLE_DATA += APP_BUNDLE_FRAMEWORKS

        QMAKE_RPATHDIR += @executable_path/../Frameworks
    }
}

# The release channel is read from the version: "0.7.0-dev.3" builds
# LavArtemis Dev, installed next to the stable app (own organisation name,
# install folder and installer codes). Windows resources and the MSI need a
# numeric version, so the Dev build number becomes a fourth component
# (0.7.0.3); VERSION_STR keeps the readable string for the UI and the updater.
LAV_VERSION_STR = $$cat(version.txt)
LAV_VERSION_NUM = $$replace(LAV_VERSION_STR, "-dev\.", ".")
contains(LAV_VERSION_STR, ".*-dev\..*") {
    DEFINES += LAV_DEV_CHANNEL
    # Dev icon (blueprint tile + green DEV pill), see docs/branding in LavArtemis.
    win32: RC_ICONS = lavartemis-dev.ico
}
# Testbench client (qmake CONFIG+=lav_test): same sources, own settings, no
# discovery, no updater. Implies the Dev channel (v2 interface). Nothing here
# is active in any other build.
lav_test {
    DEFINES += LAV_TEST_BUILD LAV_DEV_CHANNEL
    # No QT += testlib: it adds CONFIG += console, and a console-subsystem exe opens a console
    # window that takes the foreground when launched from a GUI program. app/testctl sends its
    # events itself (QTest would also run nested event loops).
    TARGET = LavArtemisTest
    win32: RC_ICONS = lavartemis-dev.ico
    # Testbench command channel (app/testctl): QLocalServer "lavartemis-test"
    SOURCES += backend/testguard.cpp \
        testctl/hiddenwindows.cpp \
        testctl/testprotocol.cpp \
        testctl/uiprobe.cpp \
        testctl/testcontrol.cpp
    HEADERS += backend/testguard.h streaming/input/testinput.h \
        testctl/hiddenwindows.h \
        testctl/testprotocol.h \
        testctl/uiprobe.h \
        testctl/testcontrol.h
    # testctl/hiddenwindows.cpp: SetWindowSubclass, DWMWA_CLOAK (the windows never seen)
    win32: LIBS += -lcomctl32 -ldwmapi
}
VERSION = $$LAV_VERSION_NUM
DEFINES += VERSION_STR=\\\"$$LAV_VERSION_STR\\\"
