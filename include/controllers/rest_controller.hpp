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

class RestController : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isLoading READ isLoading NOTIFY loadingChanged)
    Q_PROPERTY(AuthModel* authModel READ authModel WRITE setAuthModel NOTIFY authModelChanged)

public:
    explicit RestController(QObject* parent = nullptr);

    bool isLoading() const { return m_isLoading; }
    AuthModel* authModel() const { return m_authModel; }
    void setAuthModel(AuthModel* model);

    Q_INVOKABLE void executeRequest(const QString& method, const QString& url,
                                    const QVariantList& headers, const QString& body);
    Q_INVOKABLE void executeRequestWithQuery(const QString& method, const QString& url,
                                             const QVariantList& headers, const QString& body,
                                             const QString& queryString);
    Q_INVOKABLE void cancelRequest();
    Q_INVOKABLE void exportResponse(const QString& format);
    Q_INVOKABLE void saveResponseToFile(const QString& filePath, const QString& format,
                                        const QVariantMap& response);
    Q_INVOKABLE void applyCertificateProfile(const QVariantMap& profile);

signals:
    void loadingChanged();
    void authModelChanged();
    void responseReceived(const QVariantMap& response);
    void errorOccurred(const QString& error);
    void exportRequested(const QString& format, const QVariantMap& response);
    void exportCompleted();

private:
    bool validateRequest(const QString& method, const QString& url);
    RequestConfig prepareConfig(const QString& method, const QString& url,
                                const QVariantList& headers, const QString& body);
    void checkRequest();

    bool m_isLoading{false};
    AuthModel* m_authModel{nullptr};
    RestHandler m_handler;
    std::future<RequestResult> m_currentRequest;
    QVariantMap m_lastResponse;
};

} // namespace flowdriver::ui
