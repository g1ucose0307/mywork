#pragma once

#include <QString>

class QWidget;

namespace swiftest::client_preview {
QWidget *createPage(const QString &uivId, QWidget *parent);
}
