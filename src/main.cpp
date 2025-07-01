#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include "models/headers_model.hpp"
#include "models/body_model.hpp"
#include "models/auth_model.hpp"
#include "models/response_model.hpp"
#include "models/request_manager.hpp"
#include "models/query_model.hpp"
#include "models/workspace_model.hpp"

int main(int argc, char *argv[]) {
    QGuiApplication app(argc, argv);
    
    // Set application info for QStandardPaths
    QCoreApplication::setOrganizationName("FlowDriver");
    QCoreApplication::setOrganizationDomain("flowdriver.dev");
    QCoreApplication::setApplicationName("FlowDriver");
    
    qmlRegisterType<flowdriver::ui::HeadersModel>("FlowDriver.UI", 1, 0, "HeadersModel");
    qmlRegisterType<flowdriver::ui::BodyModel>("FlowDriver.UI", 1, 0, "BodyModel");
    qmlRegisterType<flowdriver::ui::AuthModel>("FlowDriver.UI", 1, 0, "AuthModel");
    qmlRegisterType<flowdriver::ui::QueryModel>("FlowDriver.UI", 1, 0, "QueryModel");
    qmlRegisterType<flowdriver::ui::ResponseModel>("FlowDriver.UI", 1, 0, "ResponseModel");
    qmlRegisterType<FlowDriver::WorkspaceModel>("FlowDriver.UI", 1, 0, "WorkspaceModel");

    // Main manager for handling requests
    qmlRegisterType<flowdriver::ui::RequestManager>("FlowDriver.UI", 1, 0, "RequestManager");
    
    QQmlApplicationEngine engine;
    
    // Add QML import paths
    engine.addImportPath("qrc:/");
    engine.addImportPath(QCoreApplication::applicationDirPath() + "/qml");
    
    engine.load(QUrl(QStringLiteral("qrc:/main.qml")));
    
    return app.exec();
} 
