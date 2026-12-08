#include "page_factory.h"
#include <QComboBox>
#include <QDialog>
#include <QDialogButtonBox>
#include <QFormLayout>
#include <QHeaderView>
#include <QHBoxLayout>
#include <QLabel>
#include <QLineEdit>
#include <QPainter>
#include <QPainterPath>
#include <QPushButton>
#include <QScrollArea>
#include <QTableWidget>
#include <QVBoxLayout>
#include <cmath>

namespace swiftest::client_preview {
namespace {
QLabel *label(const QString &text, QWidget *parent, int size = 15) {
  auto *result = new QLabel(text, parent);
  auto font = result->font(); font.setPixelSize(size); result->setFont(font);
  result->setWordWrap(true);
  return result;
}
QWidget *wrap(QWidget *content, QWidget *parent) {
  auto *scroll = new QScrollArea(parent);
  scroll->setWidgetResizable(true);
  scroll->setWidget(content);
  scroll->setStyleSheet("QScrollArea { border: none; background: #f7f9fc; } QWidget { background: #f7f9fc; color: #243347; }");
  return scroll;
}
QVBoxLayout *column(QWidget *widget) {
  auto *layout = new QVBoxLayout(widget);
  layout->setContentsMargins(24, 20, 24, 24);
  layout->setSpacing(14);
  return layout;
}
QLabel *heading(const QString &text, QWidget *parent) {
  auto *item = label(text, parent, 22);
  auto font = item->font(); font.setBold(true); item->setFont(font);
  return item;
}
QPushButton *button(const QString &text, const QString &iconKey, QWidget *parent) {
  auto *item = new QPushButton(text, parent);
  item->setProperty("iconKey", iconKey);
  item->setMinimumHeight(34);
  auto font = item->font(); font.setPixelSize(14); item->setFont(font);
  return item;
}

class Waveform final : public QWidget {
public:
  explicit Waveform(QWidget *parent = nullptr) : QWidget(parent) { setMinimumSize(400, 240); }
  void setSample(bool value) { sample_ = value; update(); }
protected:
  void paintEvent(QPaintEvent *) override {
    QPainter p(this); p.setRenderHint(QPainter::Antialiasing);
    p.fillRect(rect(), QColor("#ffffff"));
    const QRectF area = QRectF(rect()).adjusted(54, 22, -20, -42);
    p.setPen(QColor("#dce3ed"));
    for (int i = 0; i <= 4; ++i) {
      const qreal x = area.left() + area.width() * i / 4;
      const qreal y = area.top() + area.height() * i / 4;
      p.drawLine(QPointF(x, area.top()), QPointF(x, area.bottom()));
      p.drawLine(QPointF(area.left(), y), QPointF(area.right(), y));
    }
    p.setPen(QColor("#52637a"));
    p.drawText(QRectF(4, 18, 44, 20), Qt::AlignRight, QStringLiteral("幅值"));
    p.drawText(QRectF(area.left(), area.bottom() + 8, area.width(), 24), Qt::AlignCenter, QStringLiteral("时间 →"));
    if (!sample_) {
      p.drawText(area, Qt::AlignCenter, QStringLiteral("等待数据\n模拟状态：未连接采样源"));
      return;
    }
    p.setPen(QPen(QColor("#147cb8"), 2));
    QPainterPath path;
    for (int i = 0; i <= 200; ++i) {
      const qreal x = area.left() + area.width() * i / 200;
      const qreal y = area.center().y() - std::sin(i * 0.14) * area.height() * 0.30;
      if (i == 0) path.moveTo(x, y); else path.lineTo(x, y);
    }
    p.drawPath(path);
    p.setPen(QColor("#a34d17"));
    p.drawText(area.adjusted(10, 10, -10, -10), Qt::AlignTop | Qt::AlignRight, QStringLiteral("Mock · 固定波形"));
  }
private:
  bool sample_ = false;
};

QWidget *scope(QWidget *parent) {
  auto *content = new QWidget;
  auto *v = column(content);
  v->addWidget(heading(QStringLiteral("UIV-303 示波器"), content));
  v->addWidget(label(QStringLiteral("纯界面演示（Mock） · 不采样、不保存"), content));
  auto *tools = new QHBoxLayout;
  auto *mode = new QComboBox(content);
  mode->addItems({QStringLiteral("等待数据"), QStringLiteral("演示样本（Mock）")});
  auto *channel = new QComboBox(content); channel->addItems({QStringLiteral("通道 A"), QStringLiteral("通道 B")});
  auto *range = new QComboBox(content); range->addItems({QStringLiteral("10 秒"), QStringLiteral("30 秒"), QStringLiteral("60 秒")});
  tools->addWidget(label(QStringLiteral("数据"), content)); tools->addWidget(mode);
  tools->addWidget(label(QStringLiteral("通道"), content)); tools->addWidget(channel);
  tools->addWidget(label(QStringLiteral("时间范围"), content)); tools->addWidget(range);
  tools->addStretch(); v->addLayout(tools);
  auto *wave = new Waveform(content); v->addWidget(wave, 1);
  auto *state = label(QStringLiteral("数据状态：等待数据；模拟采样源不可用"), content);
  v->addWidget(state);
  QObject::connect(mode, QOverload<int>::of(&QComboBox::currentIndexChanged), wave, [=](int i) {
    wave->setSample(i == 1);
    state->setText(i == 1 ? QStringLiteral("数据状态：固定演示样本（Mock）") : QStringLiteral("数据状态：等待数据；模拟采样源不可用"));
  });
  return wrap(content, parent);
}

QDialog *rigDialog(QWidget *parent) {
  auto *dialog = new QDialog(parent);
  dialog->setWindowTitle(QStringLiteral("UIV-501 新建试验台 · Mock"));
  dialog->resize(720, 480);
  auto *v = column(dialog);
  v->addWidget(heading(QStringLiteral("新建试验台"), dialog));
  v->addWidget(label(QStringLiteral("纯界面演示（Mock） · 不写入目录"), dialog));
  auto *form = new QFormLayout;
  form->addRow(QStringLiteral("所属目录"), label(QStringLiteral("演示目录 / 测试项目"), dialog));
  auto *name = new QLineEdit(dialog); name->setPlaceholderText(QStringLiteral("请输入试验台名称"));
  form->addRow(QStringLiteral("试验台名称"), name); v->addLayout(form);
  auto *hint = label(QStringLiteral("名称不能为空"), dialog); v->addWidget(hint);
  v->addStretch();
  auto *actions = new QDialogButtonBox(QDialogButtonBox::Ok | QDialogButtonBox::Cancel, dialog);
  actions->button(QDialogButtonBox::Ok)->setText(QStringLiteral("演示确认"));
  actions->button(QDialogButtonBox::Cancel)->setText(QStringLiteral("取消"));
  actions->button(QDialogButtonBox::Ok)->setEnabled(false);
  v->addWidget(actions);
  QObject::connect(name, &QLineEdit::textChanged, dialog, [=](const QString &value) {
    const bool valid = !value.trimmed().isEmpty();
    actions->button(QDialogButtonBox::Ok)->setEnabled(valid);
    hint->setText(valid ? QStringLiteral("仅演示输入；不会创建真实试验台") : QStringLiteral("名称不能为空"));
  });
  QObject::connect(actions, &QDialogButtonBox::accepted, dialog, &QDialog::accept);
  QObject::connect(actions, &QDialogButtonBox::rejected, dialog, &QDialog::reject);
  return dialog;
}

QWidget *catalog(QWidget *parent) {
  auto *content = new QWidget;
  auto *v = column(content);
  v->addWidget(heading(QStringLiteral("UIV-201 测试目录"), content));
  v->addWidget(label(QStringLiteral("纯界面演示（Mock） · 三条固定样本"), content));
  auto *actions = new QHBoxLayout;
  auto *load = button(QStringLiteral("加载测试…"), QStringLiteral("ICO.TEST.LOAD"), content);
  auto *newRig = button(QStringLiteral("新建试验台"), QStringLiteral("ICO.EDIT.NEW"), content);
  actions->addWidget(load); actions->addWidget(newRig); actions->addStretch(); v->addLayout(actions);
  auto *reason = label(QStringLiteral("加载不可用：演示未连接测试服务"), content); v->addWidget(reason);
  load->setEnabled(false); load->setToolTip(reason->text());
  auto *table = new QTableWidget(3, 3, content);
  table->setHorizontalHeaderLabels({QStringLiteral("测试名"), QStringLiteral("所属 Rig／配置"), QStringLiteral("版本")});
  const QString rows[3][3] = {{QStringLiteral("轴向振动"), QStringLiteral("Rig-A／标准配置"), QStringLiteral("1.0")}, {QStringLiteral("温度循环"), QStringLiteral("Rig-B／环境配置"), QStringLiteral("2.1")}, {QStringLiteral("压力响应"), QStringLiteral("Rig-C／液压配置"), QStringLiteral("1.3")}};
  for (int r = 0; r < 3; ++r) for (int c = 0; c < 3; ++c) table->setItem(r, c, new QTableWidgetItem(rows[r][c]));
  table->setSelectionBehavior(QAbstractItemView::SelectRows);
  table->setSelectionMode(QAbstractItemView::SingleSelection);
  table->setEditTriggers(QAbstractItemView::NoEditTriggers);
  table->horizontalHeader()->setStretchLastSection(true);
  table->setMinimumHeight(210); v->addWidget(table, 1);
  auto *selected = label(QStringLiteral("已选：无"), content);
  auto *loaded = label(QStringLiteral("已加载：无（演示限制）"), content);
  auto *properties = label(QStringLiteral("只读属性：请选择测试"), content);
  v->addWidget(selected); v->addWidget(loaded); v->addWidget(properties);
  QObject::connect(table, &QTableWidget::currentCellChanged, content, [=](int row, int, int, int) {
    if (row < 0) return;
    selected->setText(QStringLiteral("已选：") + rows[row][0]);
    properties->setText(QStringLiteral("只读属性：%1 · %2 · 版本 %3").arg(rows[row][0], rows[row][1], rows[row][2]));
  });
  QObject::connect(newRig, &QPushButton::clicked, content, [=] {
    auto *dialog = rigDialog(content->window()); dialog->exec(); delete dialog; newRig->setFocus();
  });
  return wrap(content, parent);
}

QWidget *monitor(QWidget *parent) {
  auto *content = new QWidget;
  auto *v = column(content);
  v->addWidget(heading(QStringLiteral("UIV-301 操作员监视"), content));
  v->addWidget(label(QStringLiteral("纯界面演示（Mock） · 对象：Rig-A / 标准配置 / 轴向振动"), content));
  auto *canvas = new Waveform(content); v->addWidget(canvas, 1);
  v->addWidget(label(QStringLiteral("监视画布：等待数据 · 模拟监视源不可用"), content));
  v->addWidget(label(QStringLiteral("告警摘要：无演示告警数据"), content));
  v->addWidget(label(QStringLiteral("UIV-302 控制带 · 所有运行控制在演示中不可用"), content));
  auto *controls = new QHBoxLayout;
  const QStringList names = {QStringLiteral("启动"), QStringLiteral("开始"), QStringLiteral("步进"), QStringLiteral("保持"), QStringLiteral("继续"), QStringLiteral("停止"), QStringLiteral("安全停机")};
  for (const auto &name : names) {
    const QString key = name == QStringLiteral("停止") ? QStringLiteral("ICO.RUN.STOP") : name == QStringLiteral("安全停机") ? QStringLiteral("ICO.RUN.SHUTDOWN") : QString();
    auto *control = button(name, key, content);
    control->setEnabled(false); control->setToolTip(QStringLiteral("纯界面演示：未连接运行控制服务"));
    controls->addWidget(control);
  }
  v->addLayout(controls);
  v->addWidget(label(QStringLiteral("不可用原因：纯界面演示未连接运行控制服务；不会下发设备命令"), content));
  return wrap(content, parent);
}
}

QWidget *createPage(const QString &uivId, QWidget *parent) {
  if (uivId == QStringLiteral("UIV-201")) return catalog(parent);
  if (uivId == QStringLiteral("UIV-301")) return monitor(parent);
  if (uivId == QStringLiteral("UIV-303")) return scope(parent);
  if (uivId == QStringLiteral("UIV-501")) return rigDialog(parent);
  return nullptr;
}
}
