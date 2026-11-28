// FPS Buttons - adds small "30" / "60" buttons to the OBS status bar.
// No Q_OBJECT / moc needed: everything uses lambdas.

#include <obs-module.h>
#include <obs-frontend-api.h>
#include <util/config-file.h>

#include <QMainWindow>
#include <QStatusBar>
#include <QWidget>
#include <QFrame>
#include <QHBoxLayout>
#include <QPushButton>
#include <QTimer>
#include <QPointer>
#include <cmath>

OBS_DECLARE_MODULE()
OBS_MODULE_AUTHOR("local")

MODULE_EXPORT const char *obs_module_description(void)
{
	return "Status bar buttons to switch between 30 and 60 FPS";
}

static QPointer<QWidget> g_box;
static QPointer<QPushButton> g_b30;
static QPointer<QPushButton> g_b60;

// Flat, text-like buttons so they blend with the status bar labels.
static const char *kStyle =
	"QPushButton { padding: 1px 6px; margin: 0px; min-width: 0px; min-height: 0px;"
	" border: none; border-radius: 3px; background: transparent; color: palette(window-text); }"
	"QPushButton:hover { background: rgba(127,127,127,0.25); }"
	"QPushButton:checked { background: palette(highlight); color: palette(highlighted-text); }";

static double current_fps()
{
	obs_video_info ovi = {};
	if (!obs_get_video_info(&ovi) || ovi.fps_den == 0)
		return 0.0;
	return (double)ovi.fps_num / (double)ovi.fps_den;
}

static void refresh_buttons()
{
	if (!g_b30 || !g_b60)
		return;
	long fps = lround(current_fps());
	g_b30->setChecked(fps == 30);
	g_b60->setChecked(fps == 60);
	bool locked = obs_video_active();
	QString tip = locked ? QString::fromUtf8("หยุด Stream/Record/Replay/Virtual Cam ก่อนถึงจะเปลี่ยน FPS ได้")
			     : QString::fromUtf8("กดเพื่อเปลี่ยน FPS");
	g_b30->setToolTip(tip);
	g_b60->setToolTip(tip);
}

static void set_fps(int fps)
{
	if (obs_video_active()) {
		blog(LOG_WARNING, "[fps-buttons] cannot change FPS while outputs are active");
		refresh_buttons();
		return;
	}

	config_t *cfg = obs_frontend_get_profile_config();
	if (!cfg)
		return;

	char buf[8];
	snprintf(buf, sizeof(buf), "%d", fps);
	config_set_uint(cfg, "Video", "FPSType", 0); // "Common FPS Values"
	config_set_string(cfg, "Video", "FPSCommon", buf);
	config_set_uint(cfg, "Video", "FPSInt", (uint64_t)fps);
	config_save_safe(cfg, "tmp", nullptr);

	obs_frontend_reset_video();
	blog(LOG_INFO, "[fps-buttons] FPS set to %d (now %.2f)", fps, current_fps());
	refresh_buttons();
}

static void add_buttons()
{
	if (g_box)
		return;
	auto *main = static_cast<QMainWindow *>(obs_frontend_get_main_window());
	if (!main || !main->statusBar())
		return;

	// A QFrame placed inside OBS's own StatusBarWidget, next to "fpsFrame", so the
	// active theme's "StatusBarWidget > QFrame" rule gives it the same divider and
	// padding as the built-in segments (CPU, FPS, ...).
	auto *frame = new QFrame();
	frame->setObjectName("fpsButtonsFrame");
	frame->setFrameShape(QFrame::NoFrame);
	frame->setFrameShadow(QFrame::Plain);
	frame->setLineWidth(0);
	g_box = frame;

	auto *lay = new QHBoxLayout(frame);
	lay->setContentsMargins(0, 0, 0, 0);
	lay->setSpacing(4);

	g_b30 = new QPushButton("30");
	g_b60 = new QPushButton("60");
	for (QPushButton *b : {g_b30.data(), g_b60.data()}) {
		b->setCheckable(true);
		b->setFocusPolicy(Qt::NoFocus);
		b->setCursor(Qt::PointingHandCursor);
		b->setStyleSheet(kStyle);
		lay->addWidget(b);
	}
	QObject::connect(g_b30, &QPushButton::clicked, [] { set_fps(30); });
	QObject::connect(g_b60, &QPushButton::clicked, [] { set_fps(60); });

	QFrame *fpsFrame = main->statusBar()->findChild<QFrame *>("fpsFrame");
	QWidget *statusWidget = fpsFrame ? fpsFrame->parentWidget() : nullptr;
	auto *statusLayout = statusWidget ? qobject_cast<QHBoxLayout *>(statusWidget->layout()) : nullptr;
	if (statusLayout) {
		int idx = statusLayout->indexOf(fpsFrame);
		statusLayout->insertWidget(idx + 1, frame);
	} else {
		// Layout changed in some future OBS version: still work, just less integrated.
		blog(LOG_INFO, "[fps-buttons] fpsFrame not found, using addPermanentWidget");
		main->statusBar()->addPermanentWidget(frame);
	}

	// keep in sync if FPS is changed in Settings or outputs start/stop
	auto *timer = new QTimer(g_box);
	QObject::connect(timer, &QTimer::timeout, [] { refresh_buttons(); });
	timer->start(1000);

	refresh_buttons();
}

static void on_event(enum obs_frontend_event event, void *)
{
	if (event == OBS_FRONTEND_EVENT_FINISHED_LOADING)
		add_buttons();
	else if (event == OBS_FRONTEND_EVENT_PROFILE_CHANGED)
		refresh_buttons();
}

bool obs_module_load(void)
{
	obs_frontend_add_event_callback(on_event, nullptr);
	return true;
}

void obs_module_unload(void)
{
	obs_frontend_remove_event_callback(on_event, nullptr);
}
