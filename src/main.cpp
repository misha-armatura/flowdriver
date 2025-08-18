#include <QtGui/QGuiApplication>
#include <QtQml/QQmlApplicationEngine>
#include <QtQml/QQmlContext>
#include <QtQml/qqmlregistration.h>
#include <QtQuickControls2/QQuickStyle>
#include "models/workspace_model.hpp"
#include "models/request_manager.hpp"
#include "models/auth_model.hpp"
#include "models/headers_model.hpp"
#include "models/query_model.hpp"
#include "models/body_model.hpp"
#include "models/response_model.hpp"

int main(int argc, char *argv[]) {
    // Force Qt to use Basic style for full customization
    QQuickStyle::setStyle("Basic");
    
    QGuiApplication app(argc, argv);
    
    // Set application info
    app.setOrganizationName("FlowDriver");
    app.setOrganizationDomain("flowdriver.dev");
    app.setApplicationName("FlowDriver");
#ifdef FLOWDRIVER_VERSION
    app.setApplicationVersion(QString::fromUtf8(FLOWDRIVER_VERSION));
#endif
    
    // Create QML engine
    QQmlApplicationEngine engine;
    
    // Add import paths
    engine.addImportPath("qrc:/");
    engine.addImportPath("qrc:/qml");
    engine.addImportPath("qrc:/qml/theme");
    
    // Register QML types
    qmlRegisterType<flowdriver::ui::WorkspaceModel>("FlowDriver.UI", 1, 0, "WorkspaceModel");
    qmlRegisterType<flowdriver::ui::RequestManager>("FlowDriver.UI", 1, 0, "RequestManager");
    qmlRegisterType<flowdriver::ui::AuthModel>("FlowDriver.UI", 1, 0, "AuthModel");
    qmlRegisterType<flowdriver::ui::HeadersModel>("FlowDriver.UI", 1, 0, "HeadersModel");
    qmlRegisterType<flowdriver::ui::QueryModel>("FlowDriver.UI", 1, 0, "QueryModel");
    qmlRegisterType<flowdriver::ui::BodyModel>("FlowDriver.UI", 1, 0, "BodyModel");
    qmlRegisterType<flowdriver::ui::ResponseModel>("FlowDriver.UI", 1, 0, "ResponseModel");
    
    // Create models
    flowdriver::ui::WorkspaceModel workspaceModel;
    flowdriver::ui::RequestManager requestManager;
    flowdriver::ui::AuthModel authModel;
    flowdriver::ui::HeadersModel headersModel;
    flowdriver::ui::QueryModel queryModel;
    flowdriver::ui::BodyModel bodyModel;
    flowdriver::ui::ResponseModel responseModel;
    
    // Register models with QML
    engine.rootContext()->setContextProperty("workspaceModel", &workspaceModel);
    engine.rootContext()->setContextProperty("requestManager", &requestManager);
    engine.rootContext()->setContextProperty("authModel", &authModel);
    engine.rootContext()->setContextProperty("headersModel", &headersModel);
    engine.rootContext()->setContextProperty("queryModel", &queryModel);
    engine.rootContext()->setContextProperty("bodyModel", &bodyModel);
    engine.rootContext()->setContextProperty("responseModel", &responseModel);
    
    // Load main QML file
    const QUrl url("qrc:/qml/main.qml");
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [url](QObject *obj, const QUrl &objUrl) {
        if (!obj && url == objUrl)
            QCoreApplication::exit(-1);
    }, Qt::QueuedConnection);
    engine.load(url);
    
    return app.exec();
} 
