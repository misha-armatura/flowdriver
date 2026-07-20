// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include <QtGui/QGuiApplication>
#include <QtGui/QFont>
#include <QtQml/QQmlApplicationEngine>
#include <QtQml/QQmlContext>
#include <QtQml/qqmlregistration.h>
#include <QtQuickControls2/QQuickStyle>
#include "models/auth_model.hpp"
#include "models/headers_model.hpp"
#include "models/query_model.hpp"
#include "models/body_model.hpp"
#include "models/response_model.hpp"
#include "controllers/rest_controller.hpp"
#include "controllers/graphql_controller.hpp"
#include "controllers/grpc_controller.hpp"
#include "controllers/websocket_controller.hpp"
#include "controllers/zeromq_controller.hpp"
#include "models/exchange_timeline_model.hpp"
#include "controllers/flow_controller.hpp"
#include "stores/session_store.hpp"
#include "stores/context_store.hpp"
#include "stores/proto_file_store.hpp"
#include "stores/certificate_store.hpp"

#include <QTextStream>

int main(int argc, char *argv[]) {
    for (int i = 1; i < argc; ++i) {
        const QString arg = QString::fromLocal8Bit(argv[i]);
        if (arg == "--version" || arg == "-v") {
            QTextStream(stdout) << "FlowDriver "
#ifdef FLOWDRIVER_VERSION
                                << FLOWDRIVER_VERSION
#else
                                << "dev"
#endif
                                << Qt::endl;
            return 0;
        }
    }

    QQuickStyle::setStyle("Basic");
    
    QGuiApplication app(argc, argv);
#if defined(Q_OS_MACOS)
    app.setFont(QFont(QStringLiteral("Helvetica Neue")));
#elif defined(Q_OS_WIN)
    app.setFont(QFont(QStringLiteral("Segoe UI")));
#else
    app.setFont(QFont(QStringLiteral("Noto Sans")));
#endif
    
    app.setOrganizationName("FlowDriver");
    app.setOrganizationDomain("flowdriver.dev");
    app.setApplicationName("FlowDriver");
#ifdef FLOWDRIVER_VERSION
    app.setApplicationVersion(QString::fromUtf8(FLOWDRIVER_VERSION));
#endif
    
    QQmlApplicationEngine engine;
    
    engine.addImportPath("qrc:/");
    engine.addImportPath("qrc:/qml");
    engine.addImportPath("qrc:/qml/theme");
    
    qmlRegisterType<flowdriver::ui::AuthModel>("FlowDriver.UI", 1, 0, "AuthModel");
    qmlRegisterType<flowdriver::ui::HeadersModel>("FlowDriver.UI", 1, 0, "HeadersModel");
    qmlRegisterType<flowdriver::ui::QueryModel>("FlowDriver.UI", 1, 0, "QueryModel");
    qmlRegisterType<flowdriver::ui::BodyModel>("FlowDriver.UI", 1, 0, "BodyModel");
    qmlRegisterType<flowdriver::ui::ResponseModel>("FlowDriver.UI", 1, 0, "ResponseModel");
    qmlRegisterType<flowdriver::ui::RestController>("FlowDriver.UI", 1, 0, "RestController");
    qmlRegisterType<flowdriver::ui::GraphqlController>("FlowDriver.UI", 1, 0, "GraphqlController");
    qmlRegisterType<flowdriver::ui::GrpcController>("FlowDriver.UI", 1, 0, "GrpcController");
    qmlRegisterType<flowdriver::ui::WebSocketController>("FlowDriver.UI", 1, 0, "WebSocketController");
    qmlRegisterType<flowdriver::ui::ZeroMqController>("FlowDriver.UI", 1, 0, "ZeroMqController");
    qmlRegisterType<flowdriver::ui::ExchangeTimelineModel>("FlowDriver.UI", 1, 0, "ExchangeTimelineModel");
    qmlRegisterType<flowdriver::ui::FlowController>("FlowDriver.UI", 1, 0, "FlowController");
    qmlRegisterType<flowdriver::ui::SessionStore>("FlowDriver.UI", 1, 0, "SessionStore");
    qmlRegisterType<flowdriver::ui::ContextStore>("FlowDriver.UI", 1, 0, "ContextStore");
    qmlRegisterType<flowdriver::ui::ProtoFileStore>("FlowDriver.UI", 1, 0, "ProtoFileStore");
    qmlRegisterType<flowdriver::ui::CertificateStore>("FlowDriver.UI", 1, 0, "CertificateStore");
    
    flowdriver::ui::AuthModel authModel;
    flowdriver::ui::HeadersModel headersModel;
    flowdriver::ui::QueryModel queryModel;
    flowdriver::ui::BodyModel bodyModel;
    flowdriver::ui::ResponseModel responseModel;
    flowdriver::ui::RestController restController;
    flowdriver::ui::GraphqlController graphqlController;
    flowdriver::ui::GrpcController grpcController;
    flowdriver::ui::WebSocketController webSocketController;
    flowdriver::ui::ZeroMqController zeroMqController;
    flowdriver::ui::FlowController flowController;
    flowdriver::ui::SessionStore sessionStore;
    flowdriver::ui::ContextStore contextStore;
    flowdriver::ui::ProtoFileStore protoFileStore;
    flowdriver::ui::CertificateStore certificateStore;

    restController.setAuthModel(&authModel);
    graphqlController.setAuthModel(&authModel);
    grpcController.setAuthModel(&authModel);
    webSocketController.setAuthModel(&authModel);
    flowController.attach(&restController, &graphqlController, &grpcController, &webSocketController, &zeroMqController);
    flowController.setContextStore(&contextStore);
    
    engine.rootContext()->setContextProperty("authModel", &authModel);
    engine.rootContext()->setContextProperty("headersModel", &headersModel);
    engine.rootContext()->setContextProperty("queryModel", &queryModel);
    engine.rootContext()->setContextProperty("bodyModel", &bodyModel);
    engine.rootContext()->setContextProperty("responseModel", &responseModel);
    engine.rootContext()->setContextProperty("restController", &restController);
    engine.rootContext()->setContextProperty("graphqlController", &graphqlController);
    engine.rootContext()->setContextProperty("grpcController", &grpcController);
    engine.rootContext()->setContextProperty("webSocketController", &webSocketController);
    engine.rootContext()->setContextProperty("zeroMqController", &zeroMqController);
    engine.rootContext()->setContextProperty("flowController", &flowController);
    engine.rootContext()->setContextProperty("timelineModel", flowController.timelineModel());
    engine.rootContext()->setContextProperty("sessionStore", &sessionStore);
    engine.rootContext()->setContextProperty("contextStore", &contextStore);
    engine.rootContext()->setContextProperty("protoFileStore", &protoFileStore);
    engine.rootContext()->setContextProperty("certificateStore", &certificateStore);
    
    const QUrl url("qrc:/qml/main.qml");
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [url](QObject *obj, const QUrl &objUrl) {
        if (!obj && url == objUrl)
            QCoreApplication::exit(-1);
    }, Qt::QueuedConnection);
    engine.load(url);
    
    return app.exec();
} 
