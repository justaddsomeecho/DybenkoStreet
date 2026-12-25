// Display-free OpenGL renderer for captures of the assembled Godot scene.
#include <epoxy/egl.h>
#include <epoxy/gl.h>
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <jpeglib.h>
#include <time.h>

static void context(void) {
    setenv("EGL_PLATFORM", "surfaceless", 0);
    EGLDisplay display = eglGetDisplay(EGL_DEFAULT_DISPLAY);
    if (!eglInitialize(display, NULL, NULL) || !eglBindAPI(EGL_OPENGL_API))
        abort();
    EGLint cfg[] = {EGL_SURFACE_TYPE, EGL_PBUFFER_BIT, EGL_RENDERABLE_TYPE, EGL_OPENGL_BIT,
                    EGL_NONE};
    EGLConfig config;
    EGLint count;
    if (!eglChooseConfig(display, cfg, &config, 1, &count) || !count)
        abort();
    EGLContext ctx = eglCreateContext(display, config, EGL_NO_CONTEXT, NULL);
    if (!eglMakeCurrent(display, EGL_NO_SURFACE, EGL_NO_SURFACE, ctx))
        abort();
    fprintf(stderr, "%s / %s\n", glGetString(GL_RENDERER), glGetString(GL_VERSION));
}

typedef struct {
    GLuint vao, albedo;
    int effect, indices, dynamic, skinned;
} Surface;
typedef struct {
    float view[12], shadow[12], fov, focus, iris, exposure, blink;
    float eye[3], walker[3], mouth[3], direction[3], key[3], tint[3], lamp[3], beam[3], soles[12], limbs[42], gaze[2], expression[3], face_up[3], face_right[3];
} Shot;
static FILE *reel;
static int width, height, ns, lamps;
static float points[128], watts[128], clearing[4], paths[12][4];
static GLuint program[10], shadowTarget, renderTarget, resultTarget, color, depth, depthRead, blank;
static Surface *surfaces;
static float *models;
static int joint_count;
static float joints[128][12];
static GLuint portrait;
static unsigned char *pixels;
static double now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec + 1e-9 * t.tv_nsec;
}
static void get(void *dest, size_t bytes) {
    if (fread(dest, 1, bytes, reel) != bytes) {
        fprintf(stderr, "Incomplete scene data\n");
        exit(2);
    }
}
static int number(void) {
    int n;
    get(&n, 4);
    return n;
}
static char *source(int id, const char *suffix) {
    char fn[256];
    snprintf(fn, sizeof fn, "%d.%s", id, suffix);
    FILE *f = fopen(fn, "rb");
    if (!f) {
        perror(fn);
        exit(2);
    }
    fseek(f, 0, SEEK_END);
    long n = ftell(f);
    rewind(f);
    char *data = calloc(n + 1, 1);
    if (fread(data, 1, n, f) != (size_t)n)
        abort();
    fclose(f);
    return data;
}
static GLuint shader(int id, GLenum type) {
    GLuint s = glCreateShader(type);
    const char *data = source(id, type == GL_VERTEX_SHADER ? "vert" : "frag");
    glShaderSource(s, 1, &data, NULL);
    glCompileShader(s);
    GLint ok;
    glGetShaderiv(s, GL_COMPILE_STATUS, &ok);
    if (!ok) {
        char log[8192];
        glGetShaderInfoLog(s, sizeof log, 0, log);
        fprintf(stderr, "Shader %d: %s\n", id, log);
        exit(2);
    }
    free((void *)data);
    return s;
}
#define U(name) glGetUniformLocation(p, name)
static GLuint link_shader(int id) {
    GLuint p = glCreateProgram();
    glAttachShader(p, shader(id, GL_VERTEX_SHADER));
    glAttachShader(p, shader(id, GL_FRAGMENT_SHADER));
    glLinkProgram(p);
    GLint ok;
    glGetProgramiv(p, GL_LINK_STATUS, &ok);
    if (!ok) {
        char log[8192];
        glGetProgramInfoLog(p, sizeof log, 0, log);
        fprintf(stderr, "Link %d: %s\n", id, log);
        exit(2);
    }
    glUseProgram(p);
    const char *textures[] = {"field", "portrait", "atlas",    "depths",
                              "cards", "scene",    "depth_map"};
    for (int i = 0; i < 7; i++)
        glUniform1i(U(textures[i]), i);
    glUniform1i(U("castmap"), 8);
    glUniform1i(U("grocery_print"), 9);
    glUniform1i(U("coat_map"), 10);
    glUniform1i(U("tailoring"), 11);
    glUniform1i(U("relief"), 12);
    glUniform1i(U("district_print"), 13);
    glUniform1i(U("eyes"), 14);
    glUniform1i(U("collar"), 15);
    glUniform4fv(U("lamps"), 32, points);
    glUniform4fv(U("energy"), 32, watts);
    glUniform4fv(U("paths"), 12, paths[0]);
    glUniform1i(U("count"), lamps);
    return p;
}
static GLuint texture(int unit, int w, int h, GLenum format, GLenum channels, void *data) {
    GLuint tex;
    glGenTextures(1, &tex);
    glActiveTexture(GL_TEXTURE0 + unit);
    glBindTexture(GL_TEXTURE_2D, tex);
    int wrap = unit ? GL_CLAMP_TO_EDGE : GL_REPEAT;
    int point = unit == 3 || unit == 6 || unit == 8;
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, wrap);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, wrap);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, point ? GL_NEAREST : GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER,
                    point ? GL_NEAREST : GL_LINEAR_MIPMAP_LINEAR);
    glTexImage2D(GL_TEXTURE_2D, 0, format, w, h, 0, channels, GL_UNSIGNED_BYTE, data);
    if (!point)
        glGenerateMipmap(GL_TEXTURE_2D);
    return tex;
}
static GLuint target(GLuint c, GLuint d) {
    GLuint fb;
    glGenFramebuffers(1, &fb);
    glBindFramebuffer(GL_FRAMEBUFFER, fb);
    glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, c, 0);
    if (d)
        glFramebufferTexture2D(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_TEXTURE_2D, d, 0);
    if (glCheckFramebufferStatus(GL_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE)
        abort();
    return fb;
}
static void geometry(Surface *s) {
    s->effect = number();
    s->dynamic = s->effect & 8;
    s->skinned = (s->effect & 16) != 0;
    if (s->effect & 32) {
        int w = number(), h = number(), c = number();
        size_t bytes = (size_t)w * h * c;
        void *pixels = malloc(bytes);
        get(pixels, bytes);
        s->albedo = texture(1, w, h, GL_RGBA8, GL_RGBA, pixels);
        free(pixels);
    }
    s->effect %= 8;
    int n = number();
    s->indices = number();
    if (s->effect < 0 || s->effect > 6 || n > 5000000 || n <= 0)
        abort();
    GLuint buffers[2];
    glGenBuffers(2, buffers);
    glGenVertexArrays(1, &s->vao);
    glBindVertexArray(s->vao);
    size_t bytes = n * 14 * 4;
    void *data = malloc(bytes);
    get(data, bytes);
    glBindBuffer(GL_ARRAY_BUFFER, buffers[0]);
    glBufferData(GL_ARRAY_BUFFER, bytes, data, GL_STATIC_DRAW);
    free(data);
    int components[] = {3, 3, 4, 2, 2};
    size_t offset = 0;
    for (int j = 0; j < 5; j++) {
        glEnableVertexAttribArray(j);
        glVertexAttribPointer(j, components[j], GL_FLOAT, GL_FALSE, 0, (void *)offset);
        offset += components[j] * n * 4;
    }
    bytes = s->indices * 4;
    data = malloc(bytes);
    get(data, bytes);
    glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, buffers[1]);
    glBufferData(GL_ELEMENT_ARRAY_BUFFER, bytes, data, GL_STATIC_DRAW);
    free(data);
    if (s->skinned) {
        GLuint skin;
        glGenBuffers(1, &skin);
        glBindBuffer(GL_ARRAY_BUFFER, skin);
        bytes = n * 4 * sizeof(float);
        data = malloc(2 * bytes);
        get(data, 2 * bytes);
        glBufferData(GL_ARRAY_BUFFER, 2 * bytes, data, GL_STATIC_DRAW);
        free(data);
        glEnableVertexAttribArray(5);
        glVertexAttribIPointer(5, 4, GL_INT, 0, NULL);
        glEnableVertexAttribArray(6);
        glVertexAttribPointer(6, 4, GL_FLOAT, GL_FALSE, 0, (void *)bytes);
    }
}
static void init(void) {
    context();
    glViewport(0, 0, width, height);
    glPixelStorei(GL_PACK_ALIGNMENT, 1);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 1);
    lamps = number();
    get(points, sizeof points);
    get(watts, sizeof watts);
    get(clearing, sizeof clearing);
    get(paths, sizeof paths);
    const int units[] = {0, 1, 2, 9, 10, 11, 12, 13, 14, 15, 3};
    for (size_t i = 0; i < sizeof units / sizeof units[0]; i++) {
        int w = number(), h = number(), c = number();
        size_t bytes = (size_t)w * h * c;
        unsigned char *data = malloc(bytes);
        get(data, bytes);
        GLuint map = texture(units[i], w, h, c == 2 ? GL_RG8 : GL_RGBA8, c == 2 ? GL_RG : GL_RGBA, data);
        if (units[i] == 1) portrait = map;
        free(data);
    }
    FILE *cards = fopen("cards.rgb", "rb");
    if (!cards) {
        perror("cards.rgb");
        exit(2);
    }
    {
        size_t size = 2048 * 4096 * 3;
        void *data = malloc(size);
        if (fread(data, 1, size, cards) != size)
            abort();
        texture(4, 2048, 4096, GL_RGB8, GL_RGB, data);
        free(data);
        fclose(cards);
    }
    ns = number();
    joint_count = number();
    if (joint_count < 1 || joint_count > 128)
        abort();
    surfaces = calloc(ns, sizeof(Surface));
    models = calloc(ns, 12 * sizeof(float));
    for (int i = 0; i < ns; i++)
        geometry(surfaces + i);
    for (int i = 0; i < 10; i++)
        program[i] = link_shader(i);
    color = texture(5, width, height, GL_RGBA8, GL_RGBA, NULL);
    depth = texture(6, width, height, GL_DEPTH_COMPONENT24, GL_DEPTH_COMPONENT, NULL);
    // The light sprites sample the opaque depth before the final lens
    // pass. Keep a separate image to avoid a framebuffer feedback loop.
    depthRead = texture(6, width, height, GL_DEPTH_COMPONENT24, GL_DEPTH_COMPONENT, NULL);
    renderTarget = target(color, depth);
    resultTarget = target(texture(7, width, height, GL_RGBA8, GL_RGBA, NULL), 0);
    GLuint castmap = texture(8, 2048, 2048, GL_DEPTH_COMPONENT24, GL_DEPTH_COMPONENT, NULL);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_COMPARE_MODE, GL_COMPARE_REF_TO_TEXTURE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_COMPARE_FUNC, GL_LEQUAL);
    glGenFramebuffers(1, &shadowTarget);
    glBindFramebuffer(GL_FRAMEBUFFER, shadowTarget);
    glFramebufferTexture2D(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_TEXTURE_2D, castmap, 0);
    glDrawBuffer(GL_NONE);
    glReadBuffer(GL_NONE);
    if (glCheckFramebufferStatus(GL_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE)
        abort();
    glGenVertexArrays(1, &blank);
    pixels = malloc((size_t)width * height * 3);
    if (glGetError())
        abort();
}
static void matrix(int loc, const float *t) {
    float m[16] = {t[0], t[1], t[2], 0, t[3], t[4],  t[5],  0,
                   t[6], t[7], t[8], 0, t[9], t[10], t[11], 1};
    glUniformMatrix4fv(loc, 1, GL_FALSE, m);
}
static void draw(int frame, const Shot *s) {
    float t = frame / 24.f;
    float f = 1.f / tanf(s->fov * M_PI / 360.);
    float a = .016f, b = 180.f;
    float proj[16] = {f * height / width,  0, 0, 0, 0, f, 0, 0, 0, 0, (a + b) / (a - b), -1, 0, 0,
                      2 * a * b / (a - b), 0};
    // Render a depth map for the cast and the props under the key light.
    {
        GLuint p = program[9];
        glUseProgram(p);
        glBindFramebuffer(GL_FRAMEBUFFER, shadowTarget);
        glViewport(0, 0, 2048, 2048);
        glEnable(GL_DEPTH_TEST);
        glDepthMask(GL_TRUE);
        glClear(GL_DEPTH_BUFFER_BIT);
        glDisable(GL_BLEND);
        matrix(U("cast_view"), s->shadow);
        glUniformMatrix4x3fv(U("joints"), joint_count, GL_FALSE, joints[0]);
        GLint skin = U("skinned");
        GLint model = U("MODEL_MATRIX");
        for (int i = 0; i < ns; i++) {
            const Surface *obj = surfaces + i;
            if (!obj->dynamic || models[i * 12 + 10] < -900)
                continue;
            matrix(model, models + i * 12);
            glUniform1i(skin, obj->skinned);
            glBindVertexArray(obj->vao);
            glDrawElements(GL_TRIANGLES, obj->indices, GL_UNSIGNED_INT, 0);
        }
    }
    glViewport(0, 0, width, height);
    glBindFramebuffer(GL_FRAMEBUFFER, renderTarget);
    glDepthMask(GL_TRUE);
    glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
    // The sky comes first, then the sorted scene materials, then the lens pass.
    int k = 0;
    for (int i = -1; i < 9; i++) {
        if (i == 7)
            continue;
        GLuint p = program[i == -1 ? 7 : i];
        glUseProgram(p);
        glUniform1f(U("TIME"), t);
        glUniform1f(U("time"), t);
        glUniform3fv(U("CAMERA_POSITION_WORLD"), 1, s->eye);
        matrix(U("VIEW_MATRIX"), s->view);
        matrix(U("cast_view"), s->shadow);
        glUniformMatrix4fv(U("PROJECTION_MATRIX"), 1, GL_FALSE, proj);
        if (i < 0) {
            glDisable(GL_DEPTH_TEST);
            glDisable(GL_BLEND);
            glBindVertexArray(blank);
            glDrawArrays(GL_TRIANGLES, 0, 3);
            glEnable(GL_DEPTH_TEST);
            continue;
        }
        glUniform3fv(U("torch_origin"), 1, s->lamp);
        glUniform3fv(U("torch_beam"), 1, s->beam);
        if (i == 8) {
            glDisable(GL_DEPTH_TEST);
            glDisable(GL_BLEND);
            glBindFramebuffer(GL_FRAMEBUFFER, resultTarget);
            glActiveTexture(GL_TEXTURE5);
            glGenerateMipmap(GL_TEXTURE_2D);
            glUniform1f(U("focus"), s->focus);
            glUniform1f(U("iris"), s->iris);
            glUniform1f(U("exposure"), s->exposure);
            glBindVertexArray(blank);
            glDrawArrays(GL_TRIANGLES, 0, 3);
            break;
        }
        glUniform4fv(U("clearing"), 1, clearing);
        glUniform3fv(U("walker"), 1, s->walker);
        glUniform3fv(U("soles"), 4, s->soles);
        glUniform3fv(U("limbs"), 14, s->limbs);
        glUniform3fv(U("mouth"), 1, s->mouth);
        glUniform3fv(U("direction"), 1, s->direction);
        glUniform3fv(U("key_position"), 1, s->key);
        glUniform3fv(U("key_tint"), 1, s->tint);
        glUniform1f(U("blink"), s->blink);
        glUniform2fv(U("gaze"), 1, s->gaze);
        glUniform3fv(U("expression"), 1, s->expression);
        glUniform3fv(U("face_up"), 1, s->face_up);
        glUniform3fv(U("face_right"), 1, s->face_right);
        glUniform1f(U("buzz"), .99f + .01f * sinf(t * 46.f));
        if (i == 1) {
            glDepthMask(GL_FALSE);
            glEnable(GL_BLEND);
            glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
        }
        if (i == 5) {
            glCopyImageSubData(depth, GL_TEXTURE_2D, 0, 0, 0, 0,
                               depthRead, GL_TEXTURE_2D, 0, 0, 0, 0,
                               width, height, 1);
            glDisable(GL_DEPTH_TEST);
            glBlendFunc(GL_SRC_ALPHA, GL_ONE);
        }
        if (i == 6)
            glEnable(GL_DEPTH_TEST);
        GLint skin = U("skinned");
        if (i == 0)
            glUniformMatrix4x3fv(U("joints"), joint_count, GL_FALSE, joints[0]);
        GLint model = U("MODEL_MATRIX");
        for (; k < ns && surfaces[k].effect == i; k++) {
            const Surface *obj = surfaces + k;
            if (models[k * 12 + 10] < -900)
                continue;
            matrix(model, models + k * 12);
            if (i == 0) {
                glUniform1i(skin, obj->skinned);
                glUniform1i(U("officer"), obj->albedo != 0);
                glActiveTexture(GL_TEXTURE1);
                glBindTexture(GL_TEXTURE_2D, obj->albedo ? obj->albedo : portrait);
            }
            glBindVertexArray(obj->vao);
            glDrawElements(GL_TRIANGLES, obj->indices, GL_UNSIGNED_INT, 0);
        }
    }
    glReadPixels(0, 0, width, height, GL_RGB, GL_UNSIGNED_BYTE, pixels);
    GLenum err = glGetError();
    if (err) {
        fprintf(stderr, "GL error %x\n", err);
        exit(2);
    }
}
static void save(int frame, const char *prefix) {
    struct jpeg_compress_struct j;
    struct jpeg_error_mgr error;
    char path[1024];
    snprintf(path, sizeof path, "%s%05d.jpg", prefix, frame);
    FILE *out = fopen(path, "wb");
    if (!out) {
        perror(path);
        exit(2);
    }
    j.err = jpeg_std_error(&error);
    jpeg_create_compress(&j);
    jpeg_stdio_dest(&j, out);
    j.image_width = width;
    j.image_height = height;
    j.input_components = 3;
    j.in_color_space = JCS_RGB;
    jpeg_set_defaults(&j);
    j.comp_info[0].h_samp_factor = j.comp_info[0].v_samp_factor = 1;
    jpeg_set_quality(&j, 97, TRUE);
    jpeg_start_compress(&j, TRUE);
    while (j.next_scanline < j.image_height) {
        JSAMPROW row = pixels + (height - 1 - j.next_scanline) * width * 3;
        jpeg_write_scanlines(&j, &row, 1);
    }
    jpeg_finish_compress(&j);
    jpeg_destroy_compress(&j);
    fclose(out);
}
int main(int argc, char **argv) {
    if (argc < 4) {
        fprintf(stderr,
                "Usage: offscreen width height pathPrefix [start [endExclusive [stride]]]\n");
        return 2;
    }
    width = atoi(argv[1]);
    height = atoi(argv[2]);
    if (width <= 0 || height <= 0)
        return 2;
    reel = fopen("reel.bin", "rb");
    if (!reel) {
        perror("reel.bin");
        return 2;
    }
    init();
    int total = number(), start = argc > 4 ? atoi(argv[4]) : 0,
        end = argc > 5 ? atoi(argv[5]) : total, stride = argc > 6 ? atoi(argv[6]) : 1;
    if (start < 0 || end <= start || stride < 1)
        return 2;
    long pos = ftell(reel);
    int n = 0;
    double begin = now();
    for (int frame = start; frame < total && frame < end; frame += stride) {
        Shot shot;
        fseek(reel, pos + frame * (sizeof(Shot) + (ns + joint_count) * 48), SEEK_SET);
        get(&shot, sizeof shot);
        get(models, ns * 48);
        get(joints, joint_count * 48);
        draw(frame, &shot);
        save(frame, argv[3]);
        n++;
        if (n == 1 || n % 24 == 0)
            fprintf(stderr, "Frame %d | %.2f fps\n", frame, n / (now() - begin));
    }
    fprintf(stderr, "%d frames in %.2fs\n", n, now() - begin);
    fclose(reel);
    return 0;
}
