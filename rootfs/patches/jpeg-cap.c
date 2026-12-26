/* Loaded into Xtigervnc (LD_PRELOAD) by vnc-desktop: limits the JPEG quality a viewer can ask for. TigerVNC has no option for that, and at the
 * quality some TV apps want, a full-screen video needs 150 kB a picture: 10 pictures/s over 2.4 GHz Wi-Fi instead of 25.
 * POCO_JPEG_MAX = highest quality, 1-100. Colour is stored at half the resolution, like in every video.
 * build on the phone: gcc -O2 -shared -fPIC -I<libjpeg-turbo8-dev>/usr/include{,/aarch64-linux-gnu} -o jpeg-cap.so jpeg-cap.c -ldl */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <jpeglib.h>
static int cap(void) { static int c = -1; if (c < 0) { const char *e = getenv("POCO_JPEG_MAX"); c = e ? atoi(e) : 0; if (c < 1 || c > 100) c = 100; } return c; }
void jpeg_set_quality(j_compress_ptr p, int quality, boolean force) {
  static void (*real)(j_compress_ptr, int, boolean); if (!real) real = dlsym(RTLD_NEXT, "jpeg_set_quality");
  real(p, quality > cap() ? cap() : quality, force);
}
void jpeg_start_compress(j_compress_ptr p, boolean all) {
  static void (*real)(j_compress_ptr, boolean); if (!real) real = dlsym(RTLD_NEXT, "jpeg_start_compress");
  if (cap() < 100 && p->num_components == 3 && p->jpeg_color_space == JCS_YCbCr) {
    p->comp_info[0].h_samp_factor = p->comp_info[0].v_samp_factor = 2;
    for (int i = 1; i < 3; i++) p->comp_info[i].h_samp_factor = p->comp_info[i].v_samp_factor = 1;
  }
  real(p, all);
}
