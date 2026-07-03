// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include "core/types.hpp"

#include <QVariantList>
#include <QVariantMap>

namespace flowdriver::ui {

inline std::string toStdString(const QString& value) {
    return std::string(value.toUtf8().constData());
}

inline QVariantMap resultToVariantMap(const RequestResult& result) {
    QVariantMap response;
    response["statusCode"] = result.statusCode;
    response["body"] = QString::fromStdString(result.body);
    response["error"] = QString::fromStdString(result.error);
    response["time"] = static_cast<qlonglong>(result.metrics.totalTime.count());

    QVariantList headers;
    for (const auto& header : result.headers) {
        QVariantMap item;
        item["name"] = QString::fromStdString(header.name);
        item["value"] = QString::fromStdString(header.value);
        headers.append(item);
    }
    response["headers"] = headers;

    return response;
}

inline std::vector<Header> headersFromVariantList(const QVariantList& headers) {
    std::vector<Header> result;
    for (const auto& item : headers) {
        const QVariantMap map = item.toMap();
        result.push_back({toStdString(map.value("name").toString()),
                          toStdString(map.value("value").toString())});
    }
    return result;
}

} // namespace flowdriver::ui
