// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include "core/rest_handler.hpp"
#include "models/auth_model.hpp"

#include <QObject>
#include <QVariantList>
#include <QVariantMap>

#include <future>

namespace flowdriver::ui {

class GraphqlController : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isLoading READ isLoading NOTIFY loadingChanged)
    Q_PROPERTY(AuthModel* authModel READ authModel WRITE setAuthModel NOTIFY authModelChanged)

public:
    explicit GraphqlController(QObject* parent = nullptr);

    bool isLoading() const { return m_isLoading; }
    AuthModel* authModel() const { return m_authModel; }
    void setAuthModel(AuthModel* model);

    Q_INVOKABLE void executeQuery(const QString& endpoint, const QString& query,
                                  const QString& variables, const QVariantList& headers);
    Q_INVOKABLE void cancelRequest();

signals:
    void loadingChanged();
    void authModelChanged();
    void responseReceived(const QVariantMap& response);
    void errorOccurred(const QString& error);

private:
    bool validateRequest(const QString& endpoint, const QString& query, const QString& variables);
    RequestConfig prepareConfig(const QString& endpoint, const QString& query,
                                const QString& variables, const QVariantList& headers);
    void checkRequest();

    bool m_isLoading{false};
    AuthModel* m_authModel{nullptr};
    RestHandler m_handler;
    std::future<RequestResult> m_currentRequest;
};

} // namespace flowdriver::ui
