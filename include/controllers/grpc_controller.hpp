// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include "core/grpc_handler.hpp"
#include "models/auth_model.hpp"

#include <QObject>
#include <QVariantMap>

namespace flowdriver::ui {

class GrpcController : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isLoading READ isLoading NOTIFY loadingChanged)
    Q_PROPERTY(QStringList availableServices READ availableServices NOTIFY servicesChanged)
    Q_PROPERTY(QStringList currentMethods READ currentMethods NOTIFY methodsChanged)
    Q_PROPERTY(QString endpoint READ endpoint WRITE setEndpoint NOTIFY endpointChanged)
    Q_PROPERTY(bool useSSL READ useSSL WRITE setUseSSL NOTIFY useSSLChanged)
    Q_PROPERTY(QString protoFilePath READ protoFilePath WRITE setProtoFilePath NOTIFY protoFilePathChanged)
    Q_PROPERTY(bool streamingActive READ streamingActive NOTIFY streamingActiveChanged)
    Q_PROPERTY(QString currentMethodStreamType READ currentMethodStreamType NOTIFY currentMethodStreamTypeChanged)
    Q_PROPERTY(bool unaryMethodSelected READ unaryMethodSelected NOTIFY currentMethodStreamTypeChanged)
    Q_PROPERTY(AuthModel* authModel READ authModel WRITE setAuthModel NOTIFY authModelChanged)

public:
    explicit GrpcController(QObject* parent = nullptr);

    bool isLoading() const { return m_isLoading; }
    QStringList availableServices() const { return m_services; }
    QStringList currentMethods() const { return m_serviceMethods.value(m_currentService, {}); }
    QString endpoint() const { return m_endpoint; }
    bool useSSL() const { return m_useSsl; }
    QString protoFilePath() const { return m_protoFilePath; }
    bool streamingActive() const { return m_streamingActive; }
    QString currentMethodStreamType() const;
    bool unaryMethodSelected() const;
    AuthModel* authModel() const { return m_authModel; }

    void setEndpoint(const QString& endpoint);
    void setUseSSL(bool use);
    void setProtoFilePath(const QString& path);
    void setAuthModel(AuthModel* model);

    Q_INVOKABLE void loadProtoFile(const QString& path);
    Q_INVOKABLE void loadServerReflection();
    Q_INVOKABLE void setService(const QString& service);
    Q_INVOKABLE void setMethod(const QString& method);
    Q_INVOKABLE QStringList getMethods(const QString& service) const;
    Q_INVOKABLE QString getMethodStreamType(const QString& service, const QString& method) const;
    Q_INVOKABLE void setSslPem(const QString& rootCertPem, const QString& clientCertPem,
                               const QString& clientKeyPem);
    Q_INVOKABLE void applyCertificateProfile(const QVariantMap& profile);
    Q_INVOKABLE void executeUnary(const QString& requestBody);
    Q_INVOKABLE void startServerStreaming(const QString& requestBody);
    Q_INVOKABLE void startClientStreaming();
    Q_INVOKABLE void startBidirectionalStreaming();
    Q_INVOKABLE void sendStreamMessage(const QString& message);
    Q_INVOKABLE void finishClientStream();
    Q_INVOKABLE void cancelStream();

signals:
    void loadingChanged();
    void servicesChanged();
    void methodsChanged();
    void endpointChanged();
    void useSSLChanged();
    void protoFilePathChanged();
    void streamingActiveChanged();
    void currentMethodStreamTypeChanged();
    void authModelChanged();
    void responseReceived(const QVariantMap& response);
    void streamMessageReceived(const QString& message);
    void streamFinished();
    void errorOccurred(const QString& error);

private:
    RequestConfig makeConfig(const QString& body) const;
    void applyAuthAndSsl();
    void connectStreamingSignals();
    void setStreamingActive(bool active);

    void handleStreamFinished();
    void handleStreamError(const QString& error);

    bool m_isLoading{false};
    bool m_streamingActive{false};
    QStringList m_services;
    QMap<QString, QStringList> m_serviceMethods;
    QString m_endpoint{"localhost:50051"};
    bool m_useSsl{false};
    QString m_currentService;
    QString m_currentMethod;
    QString m_protoFilePath;
    QString m_rootCertPem;
    QString m_clientCertPem;
    QString m_clientKeyPem;
    AuthModel* m_authModel{nullptr};
    GrpcHandler m_handler;
};

} // namespace flowdriver::ui
