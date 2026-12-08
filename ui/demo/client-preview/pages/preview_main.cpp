#include "page_factory.h"
#include <QApplication>
#include <QComboBox>
#include <QDialog>
#include <QLabel>
#include <QMainWindow>
#include <QVBoxLayout>

int main(int argc, char **argv) {
  QApplication app(argc, argv);
  app.setApplicationName(QStringLiteral("SwifTEST 页面演示"));
  QMainWindow window;
  auto *root = new QWidget(&window);
  auto *layout = new QVBoxLayout(root);
  auto *selector = new QComboBox(root);
  selector->addItem(QStringLiteral("UIV-201 测试目录"), QStringLiteral("UIV-201"));
  selector->addItem(QStringLiteral("UIV-301 操作员监视"), QStringLiteral("UIV-301"));
  selector->addItem(QStringLiteral("UIV-303 示波器"), QStringLiteral("UIV-303"));
  selector->addItem(QStringLiteral("UIV-501 新建试验台"), QStringLiteral("UIV-501"));
  layout->addWidget(new QLabel(QStringLiteral("SwifTEST · 纯界面演示（Mock）"), root));
  layout->addWidget(selector);
  auto *host = new QWidget(root);
  auto *hostLayout = new QVBoxLayout(host);
  layout->addWidget(host, 1);
  const auto showPage = [=, &window](int index) {
    while (auto *item = hostLayout->takeAt(0)) {
      delete item->widget();
      delete item;
    }
    const QString id = selector->itemData(index).toString();
    if (id == QStringLiteral("UIV-501")) {
      if (auto *dialog = qobject_cast<QDialog *>(swiftest::client_preview::createPage(id, &window))) {
        dialog->exec();
        delete dialog;
      }
      selector->setCurrentIndex(0);
      return;
    }
    if (auto *page = swiftest::client_preview::createPage(id, host)) hostLayout->addWidget(page);
  };
  QObject::connect(selector, QOverload<int>::of(&QComboBox::currentIndexChanged), &window, showPage);
  showPage(0);
  window.setCentralWidget(root);
  window.resize(1100, 740);
  window.show();
  return app.exec();
}
