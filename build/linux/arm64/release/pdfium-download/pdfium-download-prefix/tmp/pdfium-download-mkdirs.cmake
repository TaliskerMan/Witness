# Distributed under the OSI-approved BSD 3-Clause License.  See accompanying
# file Copyright.txt or https://cmake.org/licensing for details.

cmake_minimum_required(VERSION 3.5)

file(MAKE_DIRECTORY
  "/home/freecode/Antigrav/Witness/build/linux/arm64/release/pdfium-src"
  "/home/freecode/Antigrav/Witness/build/linux/arm64/release/pdfium-build"
  "/home/freecode/Antigrav/Witness/build/linux/arm64/release/pdfium-download/pdfium-download-prefix"
  "/home/freecode/Antigrav/Witness/build/linux/arm64/release/pdfium-download/pdfium-download-prefix/tmp"
  "/home/freecode/Antigrav/Witness/build/linux/arm64/release/pdfium-download/pdfium-download-prefix/src/pdfium-download-stamp"
  "/home/freecode/Antigrav/Witness/build/linux/arm64/release/pdfium-download/pdfium-download-prefix/src"
  "/home/freecode/Antigrav/Witness/build/linux/arm64/release/pdfium-download/pdfium-download-prefix/src/pdfium-download-stamp"
)

set(configSubDirs )
foreach(subDir IN LISTS configSubDirs)
    file(MAKE_DIRECTORY "/home/freecode/Antigrav/Witness/build/linux/arm64/release/pdfium-download/pdfium-download-prefix/src/pdfium-download-stamp/${subDir}")
endforeach()
if(cfgdir)
  file(MAKE_DIRECTORY "/home/freecode/Antigrav/Witness/build/linux/arm64/release/pdfium-download/pdfium-download-prefix/src/pdfium-download-stamp${cfgdir}") # cfgdir has leading slash
endif()
