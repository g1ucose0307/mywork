#include <QApplication>
#include <QComboBox>
#include <QDebug>
#include <QEvent>
#include <QFile>
#include <QFont>
#include <QFontInfo>
#include <QFormLayout>
#include <QHash>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QKeySequence>
#include <QLabel>
#include <QLineEdit>
#include <QPushButton>
#include <QScreen>
#include <QShortcut>
#include <QShowEvent>
#include <QStringList>
#include <QTimer>
#include <QVBoxLayout>
#include <QWindow>

namespace {

const QString chinese = QStringLiteral("zh-CN");
const QString english = QStringLiteral("en-US");

QJsonObject readResource(const QString &fileName)
{
    QFile file(QStringLiteral(":/c02/resources/") + fileName);
    if (file.open(QIODevice::ReadOnly)) {
        const auto document = QJsonDocument::fromJson(file.readAll());
        if (document.isObject())
            return document.object();
    }
    qCritical().noquote() << "Invalid embedded C02 resource:" << fileName;
    return {};
}

struct Sample
{
    QString id;
    QString labelKey;
    QString stateKey;
    QString reasonKey;
};

struct Message
{
    QString text;
    QString adoptedLocale;
};

class DemoData
{
public:
    bool load(bool useMissingKeyCase)
    {
        chineseTexts_ = readResource(QStringLiteral("zh-CN.json"));
        englishTexts_ = readResource(QStringLiteral("en-US.json"));
        if (chineseTexts_.isEmpty() || englishTexts_.isEmpty())
            return false;

        if (useMissingKeyCase) {
            const auto fixture = readResource(QStringLiteral("missing-key-case.json"));
            const auto key = fixture.value(QStringLiteral("omit")).toString();
            if (fixture.value(QStringLiteral("locale")).toString() != english
                || !englishTexts_.contains(key) || !chineseTexts_.contains(key)) {
                return false;
            }
            englishTexts_.remove(key);
        }

        const auto snapshot = readResource(QStringLiteral("mock-samples.json"));
        defaultId = snapshot.value(QStringLiteral("defaultId")).toString();
        const auto entries = snapshot.value(QStringLiteral("samples")).toArray();
        for (const auto entry : entries) {
            const auto object = entry.toObject();
            const Sample sample{
                object.value(QStringLiteral("id")).toString(),
                object.value(QStringLiteral("label")).toString(),
                object.value(QStringLiteral("state")).toString(),
                object.value(QStringLiteral("reason")).toString()
            };
            if (sample.id.isEmpty() || sampleById.contains(sample.id)
                || !chineseTexts_.contains(sample.labelKey)
                || !chineseTexts_.contains(sample.stateKey)
                || !chineseTexts_.contains(sample.reasonKey)) {
                return false;
            }
            sampleIds.append(sample.id);
            sampleById.insert(sample.id, sample);
        }
        return sampleById.contains(defaultId);
    }

    Message resolve(const QString &key, const QString &locale) const
    {
        if (locale == english) {
            const auto translated = englishTexts_.value(key).toString();
            if (!translated.isEmpty())
                return {translated, english};
        }

        const auto base = chineseTexts_.value(key).toString();
        if (!base.isEmpty())
            return {base, chinese};

        qWarning().noquote() << "resource key=" + key << "target=" + locale << "adopted=missing";
        return {QStringLiteral("[%1]").arg(key), {}};
    }

    QString defaultId;
    QStringList sampleIds;
    QHash<QString, Sample> sampleById;

private:
    QJsonObject chineseTexts_;
    QJsonObject englishTexts_;
};

class DemoWindow final : public QWidget
{
public:
    explicit DemoWindow(const DemoData &data) : data_(data)
    {
        mock_ = new QLabel(this);
        QFont mockFont = mock_->font();
        mockFont.setBold(true);
        mock_->setFont(mockFont);

        sample_ = new QComboBox(this);
        sample_->setObjectName(QStringLiteral("mockSample"));
        for (const auto &id : data_.sampleIds)
            sample_->addItem(QString(), id);
        sample_->setCurrentIndex(sample_->findData(data_.defaultId));

        input_ = new QLineEdit(this);
        input_->setObjectName(QStringLiteral("testInput"));
        sampleLabel_ = new QLabel(this);
        sampleLabel_->setBuddy(sample_);
        inputLabel_ = new QLabel(this);
        inputLabel_->setBuddy(input_);

        state_ = new QLabel(this);
        reason_ = new QLabel(this);
        note_ = new QLabel(this);
        metrics_ = new QLabel(this);
        language_ = new QPushButton(this);
        language_->setObjectName(QStringLiteral("switchLanguage"));

        auto *form = new QFormLayout;
        form->addRow(sampleLabel_, sample_);
        form->addRow(inputLabel_, input_);

        auto *layout = new QVBoxLayout(this);
        layout->addWidget(mock_);
        layout->addLayout(form);
        layout->addWidget(state_);
        layout->addWidget(reason_);
        layout->addWidget(note_);
        layout->addStretch();
        layout->addWidget(metrics_);
        layout->addWidget(language_, 0, Qt::AlignLeft);

        setTabOrder(sample_, input_);
        setTabOrder(input_, language_);
        sample_->setFocus();

        connect(sample_, &QComboBox::currentIndexChanged, this, &DemoWindow::renderSample);
        connect(language_, &QPushButton::clicked, this, &DemoWindow::toggleLocale);
        auto *shortcut = new QShortcut(QKeySequence(shortcutText_), this);
        connect(shortcut, &QShortcut::activated, this, &DemoWindow::toggleLocale);

        metricsUpdate_.setSingleShot(true);
        connect(&metricsUpdate_, &QTimer::timeout, this, &DemoWindow::updateMetrics);
        renderLanguage();
        resize(sizeHint().expandedTo(QSize(500, 280)));
    }

protected:
    void showEvent(QShowEvent *event) override
    {
        QWidget::showEvent(event);
        auto *handle = windowHandle();
        if (!handle)
            return;

        if (observedWindow_ != handle) {
            observedWindow_ = handle;
            handle->installEventFilter(this);
            connect(handle, &QWindow::screenChanged, this, &DemoWindow::bindScreen);
        }
        bindScreen(handle->screen());
    }

    void resizeEvent(QResizeEvent *event) override
    {
        QWidget::resizeEvent(event);
        metricsUpdate_.start();
    }

    bool eventFilter(QObject *object, QEvent *event) override
    {
#if QT_VERSION >= QT_VERSION_CHECK(6, 6, 0)
        if (object == observedWindow_ && event->type() == QEvent::DevicePixelRatioChange)
            metricsUpdate_.start();
#endif
        return QWidget::eventFilter(object, event);
    }

private:
    QString text(const QString &key) const
    {
        return data_.resolve(key, locale_).text;
    }

    QString tracedText(const QString &key) const
    {
        const auto message = data_.resolve(key, locale_);
        qInfo().noquote() << "resource key=" + key << "target=" + locale_
                          << "adopted=" + message.adoptedLocale << "text=" + message.text;
        return message.text;
    }

    void renderLanguage()
    {
        setWindowTitle(tracedText(QStringLiteral("ui.c02.title")));
        mock_->setText(text(QStringLiteral("ui.c02.mock")));
        sampleLabel_->setText(text(QStringLiteral("ui.c02.sample.label")));
        inputLabel_->setText(text(QStringLiteral("ui.c02.input.label")));
        language_->setText(text(QStringLiteral("ui.c02.language.switch")).arg(shortcutText_));
        note_->setText(tracedText(QStringLiteral("ui.c02.note")));

        for (int index = 0; index < sample_->count(); ++index) {
            const auto id = sample_->itemData(index).toString();
            sample_->setItemText(index, text(data_.sampleById.value(id).labelKey));
        }
        renderSample();
        updateMetrics();
    }

    void renderSample()
    {
        const auto sample = data_.sampleById.value(sample_->currentData().toString());
        const auto state = text(sample.stateKey);
        const auto reason = text(sample.reasonKey);
        state_->setText(text(QStringLiteral("ui.c02.state")).arg(state));
        reason_->setText(text(QStringLiteral("ui.c02.reason")).arg(reason));
        qInfo().noquote() << "mock sample=" + sample.id << "locale=" + locale_
                          << "state=" + state << "reason=" + reason;
    }

    void toggleLocale()
    {
        locale_ = locale_ == chinese ? english : chinese;
        renderLanguage();
        const auto *focus = focusWidget();
        qInfo().noquote() << "language locale=" + locale_
                          << "focus=" + (focus ? focus->objectName() : QString());
    }

    void bindScreen(QScreen *screen)
    {
        disconnect(screenDpiChanged_);
        disconnect(screenGeometryChanged_);
        if (screen) {
            screenDpiChanged_ = connect(screen, &QScreen::logicalDotsPerInchChanged,
                                        this, [this] { metricsUpdate_.start(); });
            screenGeometryChanged_ = connect(screen, &QScreen::geometryChanged,
                                             this, [this] { metricsUpdate_.start(); });
        }
        metricsUpdate_.start();
    }

    void updateMetrics()
    {
        auto *handle = windowHandle();
        if (!handle || !isVisible())
            return;

        const auto ratio = QString::number(handle->devicePixelRatio(), 'g', 10);
        metrics_->setText(text(QStringLiteral("ui.c02.metrics")).arg(width()).arg(height()).arg(ratio));

        const QFontInfo font(input_->font());
        const auto *screen = handle->screen();
        const QSize screenSize = screen ? screen->size() : QSize();
        const auto report = QStringLiteral("client=%1x%2 dpr=%3 screenLogical=%4x%5 font=\"%6\" pt=%7 px=%8")
                                .arg(width()).arg(height()).arg(ratio)
                                .arg(screenSize.width()).arg(screenSize.height())
                                .arg(font.family()).arg(font.pointSizeF()).arg(font.pixelSize());
        if (report != lastMetricsReport_) {
            qInfo().noquote() << "metrics" << report;
            lastMetricsReport_ = report;
        }
    }

    const DemoData &data_;
    const QString shortcutText_ = QStringLiteral("Ctrl+L");
    QString locale_ = chinese;
    QLabel *mock_;
    QLabel *sampleLabel_;
    QLabel *inputLabel_;
    QLabel *state_;
    QLabel *reason_;
    QLabel *note_;
    QLabel *metrics_;
    QComboBox *sample_;
    QLineEdit *input_;
    QPushButton *language_;
    QWindow *observedWindow_ = nullptr;
    QMetaObject::Connection screenDpiChanged_;
    QMetaObject::Connection screenGeometryChanged_;
    QTimer metricsUpdate_;
    QString lastMetricsReport_;
};

}  // namespace

int main(int argc, char *argv[])
{
    QApplication app(argc, argv);
    QApplication::setStyle(QStringLiteral("Fusion"));
    const bool useMissingKeyCase = app.arguments().contains(QStringLiteral("--missing-key-demo"));
    qInfo().noquote() << "C02 qtBuild=" QT_VERSION_STR << "qtRuntime=" << qVersion()
                      << "platform=" + QGuiApplication::platformName()
                      << "missingKeyDemo=" << useMissingKeyCase;

    DemoData data;
    if (!data.load(useMissingKeyCase)) {
        qCritical() << "Cannot load embedded C02 demo data.";
        return 1;
    }

    DemoWindow window(data);
    window.show();
    return app.exec();
}
