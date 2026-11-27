/* Standalone Windows feasibility study. Build and run with native_probe.py. */
#define MINIAUDIO_IMPLEMENTATION
#include "miniaudio.h"
#include <windows.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

enum { BLOCK = 256, RATE = 48000, COUNT = 9000, MAX_LAYERS = 24 };
static const char *paths[] = {"assets/audio/rain_glass.wav", "assets/audio/mountain_air.wav",
                              "assets/audio/goldberg_aria.wav"};
static int compare_doubles(const void *a, const void *b)
{
    double x = *(const double *)a, y = *(const double *)b;
    return (x > y) - (x < y);
}

static int run(int layers, int device)
{
    ma_engine engine;
    ma_engine_config config = ma_engine_config_init();
    ma_sound sounds[MAX_LAYERS];
    ma_lpf_node filter;
    ma_lpf_node_config lpf = ma_lpf_node_config_init(2, RATE, 6200, 2);
    int created = 0, filter_ready = 0, success = 0;
    LARGE_INTEGER freq, start, end;
    config.noDevice = !device;
    config.channels = 2;
    config.sampleRate = RATE;
    config.noAutoStart = MA_TRUE;
    if (ma_engine_init(&config, &engine) != MA_SUCCESS) return 1;
    if (ma_lpf_node_init(ma_engine_get_node_graph(&engine), &lpf, NULL, &filter) != MA_SUCCESS) goto done;
    filter_ready = 1;
    if (ma_node_attach_output_bus(&filter, 0, ma_engine_get_endpoint(&engine), 0) != MA_SUCCESS) goto done;
    for (int i = 0; i < layers; ++i) {
        if (ma_sound_init_from_file(&engine, paths[i % 3],
                MA_SOUND_FLAG_DECODE | MA_SOUND_FLAG_NO_SPATIALIZATION, NULL, NULL, &sounds[i]) != MA_SUCCESS)
            goto done;
        ++created;
        if (ma_node_attach_output_bus(&sounds[i], 0, &filter, 0) != MA_SUCCESS) goto done;
        ma_sound_set_looping(&sounds[i], MA_TRUE);
        ma_sound_set_pan(&sounds[i], (float)((i % 7) - 3) / 7);
        ma_sound_set_volume(&sounds[i], 1.0f / layers);
        ma_sound_set_fade_in_pcm_frames(&sounds[i], 0, 1, RATE / 6);
        if (ma_sound_seek_to_pcm_frame(&sounds[i], i * 4253) != MA_SUCCESS) goto done;
        if (ma_sound_start(&sounds[i]) != MA_SUCCESS) goto done;
    }
    if (device) {
        ma_engine_set_volume(&engine, .035f);
        if (ma_engine_start(&engine) != MA_SUCCESS) goto done;
        Sleep(2200);
        ma_engine_stop(&engine);
        ma_device *output = ma_engine_get_device(&engine);
        ma_uint64 frames = ma_engine_get_time_in_pcm_frames(&engine);
        if (output == NULL || frames < RATE) goto done;
        printf("{\"backend\":\"%s\",\"framesRendered\":%llu,\"sampleRate\":%d}\n",
               ma_get_backend_name(output->pContext->backend), (unsigned long long)frames, RATE);
    } else {
        double times[COUNT], checksum = 0, sum = 0;
        float buffer[BLOCK * 2];
        int missed = 0;
        QueryPerformanceFrequency(&freq);
        for (int k = 0; k < COUNT + 100; ++k) {
            ma_uint64 read = 0;
            QueryPerformanceCounter(&start);
            ma_result result = ma_engine_read_pcm_frames(&engine, buffer, BLOCK, &read);
            QueryPerformanceCounter(&end);
            if (result != MA_SUCCESS || read != BLOCK) goto done;
            checksum += fabs(buffer[0]);
            if (k >= 100) {
                double us = (double)(end.QuadPart - start.QuadPart) * 1e6 / freq.QuadPart;
                times[k - 100] = us;
                sum += us;
                missed += us > (1e6 * BLOCK / RATE);
            }
        }
        if (checksum < .00001) goto done;
        qsort(times, COUNT, sizeof(double), compare_doubles);
        printf("{\"layers\":%d,\"meanUs\":%.3f,\"p99Us\":%.3f,\"maxUs\":%.3f,"
               "\"blocksPastDeadline\":%d,\"blocks\":%d,\"sampleRate\":%d,\"framesPerBlock\":%d}\n",
               layers, sum / COUNT, times[COUNT * 99 / 100], times[COUNT - 1], missed, COUNT, RATE, BLOCK);
    }
    success = 1;
done:
    while (created) ma_sound_uninit(&sounds[--created]);
    if (filter_ready) ma_lpf_node_uninit(&filter, NULL);
    ma_engine_uninit(&engine);
    return !success;
}

int main(int argc, char **argv)
{
    if (argc == 2 && strcmp(argv[1], "--output") == 0) return run(3, 1);
    unsigned int counts[] = {1, 6, 12, 24};
    for (unsigned int i = 0; i < sizeof(counts) / sizeof(counts[0]); ++i)
        if (run(counts[i], 0)) return 1;
    return 0;
}
