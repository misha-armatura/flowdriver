// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "controllers/graphql_controller.hpp"
#include "core/error.hpp"
#include "support/controller_utils.hpp"

#include <QTimer>
#include <QUrl>
#include <nlohmann/json.hpp>

namespace flowdriver::ui {

namespace {
constexpr int kInitialCompletionCheckMs = 2000;
constexpr int kPollCompletionMs = 500;

bool hasHeader(const std::vector<Header>& headers, std::string_view name) {
    for (const auto& header : headers) {
        if (QString::fromStdString(header.name).compare(QString::fromUtf8(name.data(), name.size()), Qt::CaseInsensitive) == 0) {
            return true;
        }
    }
    return false;
}

QString graphqlErrors(const QString& body) {
    try {
        const auto json = nlohmann::json::parse(toStdString(body));
        if (!json.contains("errors")) {
            return {};
        }
        return QString::fromStdString(json.at("errors").dump(2));
    } catch (const std::exception&) {
        return {};
    }
}
} // namespace

GraphqlController::GraphqlController(QObject* parent)
    : QObject(parent) {}

void GraphqlController::setAuthModel(AuthModel* model) {
    if (m_authModel == model) {
        return;
    }
    m_authModel = model;
    emit authModelChanged();
}

void GraphqlController::executeQuery(const QString& endpoint, const QString& query,
                                     const QString& variables, const QVariantList& headers) {
    if (m_isLoading) {
        emit errorOccurred("A GraphQL request is already in progress");
        return;
    }
    if (!validateRequest(endpoint, query, variables)) {
        return;
    }

    try {
        m_isLoading = true;
        emit loadingChanged();

        RequestConfig config = prepareConfig(endpoint, query, variables, headers);
        m_handler.validateConfig(config);
        m_currentRequest = m_handler.executeAsync(config);
        QTimer::singleShot(kInitialCompletionCheckMs, this, &GraphqlController::checkRequest);
    } catch (const Error& e) {
        m_isLoading = false;
        emit loadingChanged();
        emit errorOccurred(QString::fromStdString(e.what()));
    } catch (const std::exception& e) {
        m_isLoading = false;
        emit loadingChanged();
        emit errorOccurred(QString("GraphQL error: %1").arg(e.what()));
    }
}

void GraphqlController::cancelRequest() {
    if (!m_isLoading) {
        return;
    }
    m_handler.cancel();
    m_isLoading = false;
    emit loadingChanged();
}

bool GraphqlController::validateRequest(const QString& endpoint, const QString& query, const QString& variables) {
    if (endpoint.isEmpty()) {
        emit errorOccurred("GraphQL endpoint cannot be empty");
        return false;
    }
    if (!endpoint.startsWith("http://") && !endpoint.startsWith("https://")) {
        emit errorOccurred("GraphQL endpoint must start with http:// or https://");
        return false;
    }
    if (query.trimmed().isEmpty()) {
        emit errorOccurred("GraphQL query cannot be empty");
        return false;
    }
    if (!variables.trimmed().isEmpty()) {
        try {
            const auto parsed = nlohmann::json::parse(toStdString(variables));
            if (!parsed.is_object()) {
                emit errorOccurred("GraphQL variables must be a JSON object");
                return false;
            }
        } catch (const std::exception& e) {
            emit errorOccurred(QString("Invalid GraphQL variables JSON: %1").arg(e.what()));
            return false;
        }
    }
    return true;
}

RequestConfig GraphqlController::prepareConfig(const QString& endpoint, const QString& query,
                                               const QString& variables, const QVariantList& headers) {
    nlohmann::json body;
    body["query"] = toStdString(query);
    body["variables"] = variables.trimmed().isEmpty()
                            ? nlohmann::json::object()
                            : nlohmann::json::parse(toStdString(variables));

    RequestConfig config;
    config.method = "POST";
    config.url = toStdString(endpoint);
    config.body = body.dump();
    config.headers = headersFromVariantList(headers);

    if (m_authModel) {
        for (const auto& header : headersFromVariantList(m_authModel->getAuthHeaders())) {
            config.headers.push_back(header);
        }
    }
    if (!hasHeader(config.headers, "content-type")) {
        config.headers.push_back({"Content-Type", "application/json"});
    }
    if (!hasHeader(config.headers, "accept")) {
        config.headers.push_back({"Accept", "application/json"});
    }

    return config;
}

void GraphqlController::checkRequest() {
    if (!m_currentRequest.valid()) {
        m_isLoading = false;
        emit loadingChanged();
        return;
    }

    if (m_currentRequest.wait_for(std::chrono::milliseconds(0)) != std::future_status::ready) {
        QTimer::singleShot(kPollCompletionMs, this, &GraphqlController::checkRequest);
        return;
    }

    try {
        QVariantMap response = resultToVariantMap(m_currentRequest.get());
        const QString errors = graphqlErrors(response.value("body").toString());
        if (!errors.isEmpty()) {
            QVariantMap metadata = response.value("metadata").toMap();
            metadata["graphqlErrors"] = errors;
            response["metadata"] = metadata;
        }
        emit responseReceived(response);
    } catch (const std::exception& e) {
        emit errorOccurred(QString("GraphQL error: %1").arg(e.what()));
    }

    m_isLoading = false;
    emit loadingChanged();
}

} // namespace flowdriver::ui
