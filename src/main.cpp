// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include <QtGui/QGuiApplication>
#include <QtQml/QQmlApplicationEngine>
#include <QtQml/QQmlContext>
#include <QtQml/qqmlregistration.h>
#include <QtQuickControls2/QQuickStyle>
#include "models/auth_model.hpp"
#include "models/headers_model.hpp"
#include "models/query_model.hpp"
#include "models/body_model.hpp"
#include "models/response_model.hpp"
#include "models/rest_controller.hpp"
#include "models/grpc_controller.hpp"
#include "models/websocket_controller.hpp"
#include "models/zeromq_controller.hpp"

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
    qmlRegisterType<flowdriver::ui::GrpcController>("FlowDriver.UI", 1, 0, "GrpcController");
    qmlRegisterType<flowdriver::ui::WebSocketController>("FlowDriver.UI", 1, 0, "WebSocketController");
    qmlRegisterType<flowdriver::ui::ZeroMqController>("FlowDriver.UI", 1, 0, "ZeroMqController");
    
    flowdriver::ui::AuthModel authModel;
    flowdriver::ui::HeadersModel headersModel;
    flowdriver::ui::QueryModel queryModel;
    flowdriver::ui::BodyModel bodyModel;
    flowdriver::ui::ResponseModel responseModel;
    flowdriver::ui::RestController restController;
    flowdriver::ui::GrpcController grpcController;
    flowdriver::ui::WebSocketController webSocketController;
    flowdriver::ui::ZeroMqController zeroMqController;

    restController.setAuthModel(&authModel);
    grpcController.setAuthModel(&authModel);
    webSocketController.setAuthModel(&authModel);
    
    engine.rootContext()->setContextProperty("authModel", &authModel);
    engine.rootContext()->setContextProperty("headersModel", &headersModel);
    engine.rootContext()->setContextProperty("queryModel", &queryModel);
    engine.rootContext()->setContextProperty("bodyModel", &bodyModel);
    engine.rootContext()->setContextProperty("responseModel", &responseModel);
    engine.rootContext()->setContextProperty("restController", &restController);
    engine.rootContext()->setContextProperty("grpcController", &grpcController);
    engine.rootContext()->setContextProperty("webSocketController", &webSocketController);
    engine.rootContext()->setContextProperty("zeroMqController", &zeroMqController);
    
    const QUrl url("qrc:/qml/main.qml");
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [url](QObject *obj, const QUrl &objUrl) {
        if (!obj && url == objUrl)
            QCoreApplication::exit(-1);
    }, Qt::QueuedConnection);
    engine.load(url);
    
    return app.exec();
} 
