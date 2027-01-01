// SPDX-License-Identifier: MIT
/*
 * PipeWire module: Android's audio output as a sink.
 *
 *   context.modules = [ { name = libpipewire-module-aaudio-sink } ]
 *
 * Built with -DOPENSLES it is libpipewire-module-opensles-sink, which plays
 * through OpenSL ES instead of AAudio: for Android 7, and for phones whose
 * AAudio is broken.
 *
 * The module's arguments are the sink's properties (node.name,
 * node.description, priority.session, ...).
 *
 * Android gives its low-latency path only to streams fed by a callback, so
 * its callback, on Android's audio thread, takes frames out of a ring.
 * When little is left it wakes PipeWire's data thread, which runs the graph
 * once more: Android's audio clock drives the graph, and nothing drifts.
 * If another node drives the graph, the stream is resampled to keep the ring
 * evenly filled.
 *
 * The output is open only while the sink plays. When Android's output goes away
 * (headphones plugged in or out), it is opened again
 * (OpenSL ES moves to the new one by itself).
 *
 * Who touches what: `written` belongs to the data thread, `taken` to the
 * callback; the output is opened and closed by the main thread, and
 * nothing but its own callbacks uses it in between.
 */
#include <errno.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>

#include <spa/param/audio/format-utils.h>
#include <spa/utils/dll.h>
#include <spa/utils/result.h>
#include <pipewire/impl.h>

#ifdef OPENSLES
#include <SLES/OpenSLES.h>
#include <SLES/OpenSLES_Android.h>
#define NAME "opensles-sink"
#define API "OpenSL ES"
#define NODE_NAME "android_output_opensles"
#define NODE_DESCRIPTION "Android (OpenSL ES)"
#define PRIORITY "900"		/* below AAudio's */
#define BURST 480u		/* frames in a buffer */
#define BUFFERS 4u
#else
#ifdef __ANDROID__
/* Only calls from API 26 (Android 8.0, where AAudio came) are used. */
#include <android/versioning.h>
#undef __INTRODUCED_IN
#define __INTRODUCED_IN(api_level)
#endif
#include <aaudio/AAudio.h>
#define NAME "aaudio-sink"
#define API "AAudio"
#define NODE_NAME "android_output"
#define NODE_DESCRIPTION "Android"
#define PRIORITY "1000"
#endif

#define CHANNELS 2
#define FRAME (CHANNELS * sizeof(float))
#define RING 65536u		/* frames, a power of two */
#define RETRY_SEC 1

PW_LOG_TOPIC_STATIC(mod_topic, "mod." NAME);
#define PW_LOG_TOPIC_DEFAULT mod_topic

static const struct spa_dict_item module_props[] = {
	{ PW_KEY_MODULE_DESCRIPTION, "Android's audio output (" API ") as a sink" },
	{ PW_KEY_MODULE_USAGE, "( <properties of the sink> )" },
};

struct impl {
	struct pw_impl_module *module;
	struct spa_hook module_listener;
	struct pw_core *core;
	struct spa_hook core_listener, core_proxy_listener;
	struct pw_loop *main_loop, *data_loop;
	struct spa_source *lost, *retry;	/* main thread */
	struct spa_source *wake, *later;	/* data thread */
	struct pw_stream *stream;
	struct spa_hook stream_listener;

#ifdef OPENSLES
	SLObjectItf engine, mix, player;
	float buffers[BUFFERS][BURST * CHANNELS];
	uint32_t next;
#else
	AAudioStream *out;
#endif
	int32_t rate;
	bool playing;

	float ring[RING * CHANNELS];
	_Atomic uint32_t written, taken;	/* frames, free running */
	_Atomic uint32_t low;			/* run the graph below this many */
	_Atomic int32_t device_delay;		/* frames inside Android */
	_Atomic uint32_t shortfalls;

	/* data thread */
	struct spa_io_position *position;
	uint64_t started;			/* when the last cycle was */
	bool running;				/* it hasn't come back yet */
	struct spa_dll dll;			/* when another node drives */
	bool matching;
};

static uint32_t filled(struct impl *impl)
{
	return atomic_load_explicit(&impl->written, memory_order_acquire) -
		atomic_load_explicit(&impl->taken, memory_order_acquire);
}

/* ---- Android's side ---- */

/* Called by Android for the next n_frames; `delay` frames are still inside it. */
static void take(struct impl *impl, void *audio, uint32_t want, int64_t delay)
{
	uint32_t have = filled(impl), n = SPA_MIN(have, want);
	uint32_t at = atomic_load_explicit(&impl->taken, memory_order_relaxed);
	uint32_t first = SPA_MIN(n, RING - at % RING);
	uint32_t low = atomic_load_explicit(&impl->low, memory_order_relaxed);

	memcpy(audio, &impl->ring[at % RING * CHANNELS], first * FRAME);
	memcpy(SPA_PTROFF(audio, first * FRAME, void), impl->ring, (n - first) * FRAME);
	memset(SPA_PTROFF(audio, n * FRAME, void), 0, (want - n) * FRAME);
	atomic_store_explicit(&impl->taken, at + n, memory_order_release);
	if (n < want)
		atomic_fetch_add_explicit(&impl->shortfalls, 1, memory_order_relaxed);

	/* At least two callbacks' worth has to be left when the graph starts. */
	if (low < 2 * want) {
		low = 2 * want;
		atomic_store_explicit(&impl->low, low, memory_order_relaxed);
	}
	atomic_store_explicit(&impl->device_delay, SPA_CLAMP(delay, 0, impl->rate), memory_order_relaxed);

	if (have - n < low)
		pw_loop_signal_event(impl->data_loop, impl->wake);
}

/* open_out() opens the output (and sets the rate if there is none yet),
 * play_out() starts it, close_out() also takes one that is half open. */
#ifdef OPENSLES

static void on_data(SLAndroidSimpleBufferQueueItf queue, void *user)
{
	struct impl *impl = user;
	float *buffer = impl->buffers[impl->next++ % BUFFERS];

	take(impl, buffer, BURST, BUFFERS * BURST);
	(*queue)->Enqueue(queue, buffer, BURST * FRAME);
}

static bool open_out(struct impl *impl)
{
	SLDataLocator_AndroidSimpleBufferQueue from = {
		.locatorType = SL_DATALOCATOR_ANDROIDSIMPLEBUFFERQUEUE,
		.numBuffers = BUFFERS,
	};
	SLAndroidDataFormat_PCM_EX format = {
		.formatType = SL_ANDROID_DATAFORMAT_PCM_EX,
		.numChannels = CHANNELS,
		.sampleRate = SL_SAMPLINGRATE_48,
		.bitsPerSample = 32,
		.containerSize = 32,
		.channelMask = SL_SPEAKER_FRONT_LEFT | SL_SPEAKER_FRONT_RIGHT,
		.endianness = SL_BYTEORDER_LITTLEENDIAN,
		.representation = SL_ANDROID_PCM_REPRESENTATION_FLOAT,
	};
	SLDataLocator_OutputMix to = { .locatorType = SL_DATALOCATOR_OUTPUTMIX };
	SLDataSource source = { .pLocator = &from, .pFormat = &format };
	SLDataSink sink = { .pLocator = &to };
	const SLInterfaceID id = SL_IID_ANDROIDSIMPLEBUFFERQUEUE;
	const SLboolean required = SL_BOOLEAN_TRUE;
	SLEngineItf e;
	SLresult res;

	if ((res = slCreateEngine(&impl->engine, 0, NULL, 0, NULL, NULL)) ||
	    (res = (*impl->engine)->Realize(impl->engine, SL_BOOLEAN_FALSE)) ||
	    (res = (*impl->engine)->GetInterface(impl->engine, SL_IID_ENGINE, &e)) ||
	    (res = (*e)->CreateOutputMix(e, &impl->mix, 0, NULL, NULL)) ||
	    (res = (*impl->mix)->Realize(impl->mix, SL_BOOLEAN_FALSE)))
		goto error;
	to.outputMix = impl->mix;
	if ((res = (*e)->CreateAudioPlayer(e, &impl->player, &source, &sink, 1, &id, &required)) ||
	    (res = (*impl->player)->Realize(impl->player, SL_BOOLEAN_FALSE)))
		goto error;
	impl->rate = 48000;
	/* Android may take all its buffers at once */
	atomic_store(&impl->low, BUFFERS * BURST);
	return true;
error:
	pw_log_warn("can't open OpenSL ES: error %u", (unsigned)res);
	return false;
}

static bool play_out(struct impl *impl)
{
	SLAndroidSimpleBufferQueueItf queue;
	SLPlayItf play;
	SLresult res;
	uint32_t i;

	if ((res = (*impl->player)->GetInterface(impl->player, SL_IID_ANDROIDSIMPLEBUFFERQUEUE, &queue)) ||
	    (res = (*impl->player)->GetInterface(impl->player, SL_IID_PLAY, &play)) ||
	    (res = (*queue)->RegisterCallback(queue, on_data, impl)))
		goto error;
	for (i = 0; i < BUFFERS; i++)
		on_data(queue, impl);
	atomic_store(&impl->shortfalls, 0);	/* (those were silence on purpose) */
	if ((res = (*play)->SetPlayState(play, SL_PLAYSTATE_PLAYING)))
		goto error;
	pw_log_info("open: %d Hz, %u buffers of %u", impl->rate, BUFFERS, BURST);
	return true;
error:
	pw_log_warn("can't play through OpenSL ES: error %u", (unsigned)res);
	return false;
}

static void close_out(struct impl *impl)
{
	if (impl->player) {
		(*impl->player)->Destroy(impl->player);	/* waits for a running callback */
		pw_log_info("closed: %u callbacks found too little", atomic_exchange(&impl->shortfalls, 0));
	}
	if (impl->mix)
		(*impl->mix)->Destroy(impl->mix);
	if (impl->engine)
		(*impl->engine)->Destroy(impl->engine);
	impl->player = impl->mix = impl->engine = NULL;
}

#else /* AAudio */

static aaudio_data_callback_result_t on_data(AAudioStream *out, void *user,
		void *audio, int32_t n_frames)
{
	struct impl *impl = user;
	int64_t heard, when, delay = AAudioStream_getBufferSizeInFrames(out);

	if (AAudioStream_getTimestamp(out, CLOCK_MONOTONIC, &heard, &when) == AAUDIO_OK) {
		struct timespec now;

		clock_gettime(CLOCK_MONOTONIC, &now);
		delay = AAudioStream_getFramesWritten(out) + n_frames - heard -
			(int64_t)(SPA_TIMESPEC_TO_NSEC(&now) - when) * impl->rate / (int64_t)SPA_NSEC_PER_SEC;
	}
	take(impl, audio, n_frames, delay);
	return AAUDIO_CALLBACK_RESULT_CONTINUE;
}

static void on_error(AAudioStream *out, void *user, aaudio_result_t error)
{
	struct impl *impl = user;

	pw_loop_signal_event(impl->main_loop, impl->lost);
}

static bool open_out(struct impl *impl)
{
	AAudioStreamBuilder *b;
	aaudio_result_t res;
	int32_t burst;

	if ((res = AAudio_createStreamBuilder(&b)) != AAUDIO_OK)
		goto error;
	AAudioStreamBuilder_setPerformanceMode(b, AAUDIO_PERFORMANCE_MODE_LOW_LATENCY);
	AAudioStreamBuilder_setFormat(b, AAUDIO_FORMAT_PCM_FLOAT);
	AAudioStreamBuilder_setChannelCount(b, CHANNELS);
	/* First time Android's own: playing at another costs the low-latency path. */
	AAudioStreamBuilder_setSampleRate(b, impl->rate);
	AAudioStreamBuilder_setDataCallback(b, on_data, impl);
	AAudioStreamBuilder_setErrorCallback(b, on_error, impl);
	res = AAudioStreamBuilder_openStream(b, &impl->out);
	AAudioStreamBuilder_delete(b);
	if (res != AAUDIO_OK) {
		impl->out = NULL;
		goto error;
	}
	impl->rate = AAudioStream_getSampleRate(impl->out);
	burst = AAudioStream_getFramesPerBurst(impl->out);
	if (AAudioStream_getPerformanceMode(impl->out) == AAUDIO_PERFORMANCE_MODE_LOW_LATENCY)
		AAudioStream_setBufferSizeInFrames(impl->out, 2 * burst);
	/* two bursts, but 10 ms at least: PipeWire's threads are ordinary ones here */
	atomic_store(&impl->low, SPA_MAX(2 * burst, impl->rate / 100));
	return true;
error:
	pw_log_warn("can't open AAudio: %s", AAudio_convertResultToText(res));
	return false;
}

static bool play_out(struct impl *impl)
{
	aaudio_result_t res = AAudioStream_requestStart(impl->out);

	if (res != AAUDIO_OK) {
		pw_log_warn("can't play through AAudio: %s", AAudio_convertResultToText(res));
		return false;
	}
	pw_log_info("open: %d Hz, burst %d, Android's buffer %d, %s", impl->rate,
			AAudioStream_getFramesPerBurst(impl->out),
			AAudioStream_getBufferSizeInFrames(impl->out),
			AAudioStream_getPerformanceMode(impl->out) == AAUDIO_PERFORMANCE_MODE_LOW_LATENCY ?
			"low latency" : "normal latency");
	return true;
}

static void close_out(struct impl *impl)
{
	if (impl->out == NULL)
		return;
	pw_log_info("closed: %u callbacks found too little, Android's buffer ran dry %d times",
			atomic_exchange(&impl->shortfalls, 0), AAudioStream_getXRunCount(impl->out));
	AAudioStream_close(impl->out);		/* waits for a running callback */
	impl->out = NULL;
}

#endif

static void restart(struct impl *impl)
{
	struct timespec again = { .tv_sec = RETRY_SEC };

	pw_loop_update_timer(impl->main_loop, impl->retry, NULL, NULL, false);
	close_out(impl);
	if (!impl->playing)
		return;
	/* (no callback runs now) nothing old is played */
	atomic_store(&impl->taken, atomic_load(&impl->written));
	if (!open_out(impl) || !play_out(impl)) {
		close_out(impl);
		pw_loop_update_timer(impl->main_loop, impl->retry, &again, NULL, false);
	}
}

static void on_lost(void *data, uint64_t count)
{
	pw_log_info("Android's output went away");
	restart(data);
}

static void on_retry(void *data, uint64_t expirations)
{
	restart(data);
}

/* ---- PipeWire's side ---- */

/* Runs the graph once if the ring needs it. Android may take several cycles'
 * worth at once; programs are still asked at about the pace they expect. */
static void run_graph(struct impl *impl)
{
	struct spa_io_clock *c = impl->position ? &impl->position->clock : NULL;
	uint64_t now = pw_stream_get_nsec(impl->stream), period, next;
	uint32_t fill = filled(impl);

	if (c == NULL || !pw_stream_is_driving(impl->stream) ||
	    fill >= atomic_load_explicit(&impl->low, memory_order_relaxed))
		return;
	period = c->target_duration * SPA_NSEC_PER_SEC / c->target_rate.denom;
	/* a cycle that takes three times its length hangs: start the next */
	next = impl->started + (impl->running ? 3 * period : period * 3 / 4);
	if (now < next) {
		struct timespec at = {
			.tv_sec = next / SPA_NSEC_PER_SEC,
			.tv_nsec = next % SPA_NSEC_PER_SEC,
		};

		pw_loop_update_timer(impl->data_loop, impl->later, &at, NULL, true);
		return;
	}
	c->nsec = now;
	c->rate = c->target_rate;
	c->position += c->duration;
	c->duration = c->target_duration;
	c->delay = (int64_t)(fill + atomic_load_explicit(&impl->device_delay, memory_order_relaxed)) *
		c->rate.denom / impl->rate;
	c->rate_diff = 1.0;
	c->next_nsec = now + period;
	impl->started = now;
	impl->running = true;
	pw_stream_trigger_process(impl->stream);
}

static void on_wake(void *data, uint64_t count)
{
	run_graph(data);
}

static void on_later(void *data, uint64_t expirations)
{
	run_graph(data);
}

static void put(struct impl *impl, const void *data, uint32_t n)
{
	uint32_t at = atomic_load_explicit(&impl->written, memory_order_relaxed), first;

	n = SPA_MIN(n, RING - filled(impl));
	first = SPA_MIN(n, RING - at % RING);
	if (data != NULL) {
		memcpy(&impl->ring[at % RING * CHANNELS], data, first * FRAME);
		memcpy(impl->ring, SPA_PTROFF(data, first * FRAME, void), (n - first) * FRAME);
	} else {
		memset(&impl->ring[at % RING * CHANNELS], 0, first * FRAME);
		memset(impl->ring, 0, (n - first) * FRAME);
	}
	atomic_store_explicit(&impl->written, at + n, memory_order_release);
}

/* Another node drives: n frames come at its pace. Resamples a little so that
 * the ring stays at its level; false when they are better dropped. */
static bool match_rate(struct impl *impl, uint32_t n)
{
	uint32_t fill = filled(impl), target = atomic_load(&impl->low) + n;
	double error;

	if (!impl->matching || fill == 0) {
		spa_dll_init(&impl->dll);
		spa_dll_set_bw(&impl->dll, SPA_DLL_BW_MIN, n, impl->rate);
		impl->matching = true;
		if (fill < target)
			put(impl, NULL, target - fill);
		fill = target;
	}
	if (fill > 3 * target)
		return false;
	error = SPA_CLAMPD((double)fill - target, -256.0, 256.0);
	pw_stream_set_rate(impl->stream, spa_dll_update(&impl->dll, error));
	return true;
}

static void on_process(void *data)
{
	struct impl *impl = data;
	struct pw_buffer *buf = pw_stream_dequeue_buffer(impl->stream);
	bool driving = pw_stream_is_driving(impl->stream);

	impl->running = false;
	if (buf != NULL) {
		struct spa_data *d = &buf->buffer->datas[0];
		uint32_t offs = SPA_MIN(d->chunk->offset, d->maxsize);
		uint32_t n = SPA_MIN(d->chunk->size, d->maxsize - offs) / FRAME;

		if (driving && impl->matching) {
			impl->matching = false;
			pw_stream_set_rate(impl->stream, 0.0);
		}
		if (n > 0 && (driving || match_rate(impl, n)))
			put(impl, SPA_PTROFF(d->data, offs, void), n);
		pw_stream_queue_buffer(impl->stream, buf);
	}
	if (driving)
		pw_loop_signal_event(impl->data_loop, impl->wake);
}

static void on_io_changed(void *data, uint32_t id, void *area, uint32_t size)
{
	struct impl *impl = data;

	if (id == SPA_IO_Position)
		impl->position = area;
}

static void on_state_changed(void *data, enum pw_stream_state old,
		enum pw_stream_state state, const char *error)
{
	struct impl *impl = data;

	impl->playing = state == PW_STREAM_STATE_STREAMING;
	restart(impl);
	if (state == PW_STREAM_STATE_ERROR || state == PW_STREAM_STATE_UNCONNECTED)
		pw_impl_module_schedule_destroy(impl->module);
}

static int remove_sources(struct spa_loop *loop, bool async, uint32_t seq,
		const void *data, size_t size, void *user)
{
	struct impl *impl = user;

	if (impl->wake)
		pw_loop_destroy_source(impl->data_loop, impl->wake);
	if (impl->later)
		pw_loop_destroy_source(impl->data_loop, impl->later);
	impl->wake = impl->later = NULL;
	return 0;
}

/* Also when PipeWire quits: it takes the stream away first. */
static void on_stream_destroy(void *data)
{
	struct impl *impl = data;

	impl->playing = false;
	restart(impl);
	if (impl->data_loop)
		pw_loop_invoke(impl->data_loop, remove_sources, 0, NULL, 0, true, impl);
	spa_hook_remove(&impl->stream_listener);
	impl->stream = NULL;
}

static const struct pw_stream_events stream_events = {
	PW_VERSION_STREAM_EVENTS,
	.destroy = on_stream_destroy,
	.state_changed = on_state_changed,
	.io_changed = on_io_changed,
	.process = on_process,
};

static void on_core_error(void *data, uint32_t id, int seq, int res, const char *message)
{
	struct impl *impl = data;

	pw_log_error("error id:%u seq:%d res:%d (%s): %s", id, seq, res, spa_strerror(res), message);
	if (id == PW_ID_CORE && res == -EPIPE)
		pw_impl_module_schedule_destroy(impl->module);
}

static const struct pw_core_events core_events = {
	PW_VERSION_CORE_EVENTS,
	.error = on_core_error,
};

static void on_core_destroy(void *data)
{
	struct impl *impl = data;

	spa_hook_remove(&impl->core_listener);
	spa_hook_remove(&impl->core_proxy_listener);
	impl->core = NULL;
	pw_impl_module_schedule_destroy(impl->module);
}

static const struct pw_proxy_events core_proxy_events = {
	PW_VERSION_PROXY_EVENTS,
	.destroy = on_core_destroy,
};

static void impl_destroy(struct impl *impl)
{
	if (impl->stream)
		pw_stream_destroy(impl->stream);
	if (impl->core) {
		spa_hook_remove(&impl->core_listener);
		spa_hook_remove(&impl->core_proxy_listener);
		pw_core_disconnect(impl->core);
	}
	if (impl->lost)
		pw_loop_destroy_source(impl->main_loop, impl->lost);
	if (impl->retry)
		pw_loop_destroy_source(impl->main_loop, impl->retry);
	free(impl);
}

static void on_module_destroy(void *data)
{
	struct impl *impl = data;

	spa_hook_remove(&impl->module_listener);
	impl_destroy(impl);
}

static const struct pw_impl_module_events module_events = {
	PW_VERSION_IMPL_MODULE_EVENTS,
	.destroy = on_module_destroy,
};

static int create_stream(struct impl *impl, const char *args)
{
	struct pw_properties *props = pw_properties_new(
			PW_KEY_MEDIA_CLASS, "Audio/Sink",
			PW_KEY_NODE_NAME, NODE_NAME,
			PW_KEY_NODE_DESCRIPTION, NODE_DESCRIPTION,
			PW_KEY_PRIORITY_SESSION, PRIORITY,
			PW_KEY_PRIORITY_DRIVER, PRIORITY,
			/* as sound cards: what was played last is heard to its end */
			"node.pause-on-idle", "false",
			NULL);
	struct spa_audio_info_raw info = SPA_AUDIO_INFO_RAW_INIT(
			.format = SPA_AUDIO_FORMAT_F32,
			.rate = impl->rate,
			.channels = CHANNELS,
			.position = { SPA_AUDIO_CHANNEL_FL, SPA_AUDIO_CHANNEL_FR });
	struct spa_pod_builder b;
	const struct spa_pod *params[1];
	uint8_t buffer[1024];
	int res;

	if (props == NULL)
		return -errno;
	if (args != NULL)
		pw_properties_update_string(props, args, strlen(args));
	if ((impl->stream = pw_stream_new(impl->core, "Android", props)) == NULL)
		return -errno;
	pw_stream_add_listener(impl->stream, &impl->stream_listener, &stream_events, impl);
	spa_pod_builder_init(&b, buffer, sizeof(buffer));
	params[0] = spa_format_audio_raw_build(&b, SPA_PARAM_EnumFormat, &info);
	if ((res = pw_stream_connect(impl->stream, PW_DIRECTION_INPUT, PW_ID_ANY,
			PW_STREAM_FLAG_MAP_BUFFERS | PW_STREAM_FLAG_RT_PROCESS | PW_STREAM_FLAG_DRIVER,
			params, 1)) < 0)
		return res;
	/* (the stream can't play before the main loop runs again) */
	impl->data_loop = pw_stream_get_data_loop(impl->stream);
	impl->wake = pw_loop_add_event(impl->data_loop, on_wake, impl);
	impl->later = pw_loop_add_timer(impl->data_loop, on_later, impl);
	return impl->wake && impl->later ? 0 : -errno;
}

SPA_EXPORT
int pipewire__module_init(struct pw_impl_module *module, const char *args)
{
	struct pw_context *context = pw_impl_module_get_context(module);
	struct impl *impl;
	int res;

	PW_LOG_TOPIC_INIT(mod_topic);
	if ((impl = calloc(1, sizeof(*impl))) == NULL)
		return -errno;
	impl->module = module;

	/* Is it there at all, and at what rate? */
	if (!open_out(impl)) {
		close_out(impl);
		free(impl);
		return -ENODEV;
	}
	close_out(impl);

	impl->main_loop = pw_context_get_main_loop(context);
	impl->lost = pw_loop_add_event(impl->main_loop, on_lost, impl);
	impl->retry = pw_loop_add_timer(impl->main_loop, on_retry, impl);
	if (impl->lost == NULL || impl->retry == NULL ||
	    (impl->core = pw_context_connect(context, NULL, 0)) == NULL) {
		res = -errno;
		goto error;
	}
	pw_core_add_listener(impl->core, &impl->core_listener, &core_events, impl);
	pw_proxy_add_listener((struct pw_proxy *)impl->core, &impl->core_proxy_listener,
			&core_proxy_events, impl);
	if ((res = create_stream(impl, args)) < 0)
		goto error;
	pw_impl_module_add_listener(module, &impl->module_listener, &module_events, impl);
	pw_impl_module_update_properties(module, &SPA_DICT_INIT_ARRAY(module_props));
	return 0;
error:
	pw_log_error("can't make the sink: %s", spa_strerror(res));
	impl_destroy(impl);
	return res;
}
