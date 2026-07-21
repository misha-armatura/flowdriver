// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "controllers/rest_controller.hpp"
#include "core/error.hpp"
#include "support/controller_utils.hpp"

#include <QFile>
#include <QTextStream>
#include <QTimer>
#include <QUrl>
#include <QUrlQuery>
#include <nlohmann/json.hpp>

namespace flowdriver::ui {

namespace {
constexpr int kInitialCompletionCheckMs = 2000;
constexpr int kPollCompletionMs = 500;

QString mergeQueryStringIntoUrl(const QString& url, const QString& queryString) {
    if (queryString.isEmpty()) {
        return url;
    }

    QUrl parsedUrl(url);
    if (!parsedUrl.isValid()) {
        const QChar separator = url.contains('?') ? '&' : '?';
        return url + separator + queryString;
    }

    QUrlQuery mergedQuery(parsedUrl);
    const QUrlQuery extraQuery(queryString);
    for (const auto& [name, value] : extraQuery.queryItems(QUrl::FullyDecoded)) {
        if (!name.isEmpty()) {
            mergedQuery.addQueryItem(name, value);
        }
    }
    parsedUrl.setQuery(mergedQuery);
    return parsedUrl.toString(QUrl::FullyEncoded);
}

QString mergeQueryParamsIntoUrl(const QString& url, const QVariantList& queryParams) {
    if (queryParams.isEmpty()) {
        return url;
    }

    QUrl parsedUrl(url);
    if (!parsedUrl.isValid()) {
        return url;
    }

    QUrlQuery mergedQuery(parsedUrl);
    for (const auto& item : queryParams) {
        const QVariantMap map = item.toMap();
        const QString name = map.value("name").toString();
        if (!name.isEmpty()) {
            mergedQuery.addQueryItem(name, map.value("value").toString());
        }
    }
    parsedUrl.setQuery(mergedQuery);
    return parsedUrl.toString(QUrl::FullyEncoded);
}
} // namespace

RestController::RestController(QObject* parent)
    : QObject(parent) {}

void RestController::setAuthModel(AuthModel* model) {
    if (m_authModel == model) {
        return;
    }
    m_authModel = model;
    emit authModelChanged();
}

void RestController::executeRequest(const QString& method, const QString& url,
                                    const QVariantList& headers, const QString& body) {
    executeRequestWithQuery(method, url, headers, body, "");
}

void RestController::executeRequestWithQuery(const QString& method, const QString& url,
                                             const QVariantList& headers, const QString& body,
                                             const QString& queryString) {
    if (m_isLoading) {
        emit errorOccurred("A request is already in progress");
        return;
    }

    if (!validateRequest(method, url)) {
        return;
    }

    try {
        m_isLoading = true;
        emit loadingChanged();

        QString finalUrl = mergeQueryStringIntoUrl(url, queryString);
        if (m_authModel) {
            finalUrl = mergeQueryParamsIntoUrl(finalUrl, m_authModel->getAuthQueryParams());
        }

        RequestConfig config = prepareConfig(method, finalUrl, headers, body);
        if (m_authModel) {
            for (const auto& header : headersFromVariantList(m_authModel->getAuthHeaders())) {
                config.headers.push_back(header);
            }
        }

        m_handler.validateConfig(config);
        m_currentRequest = m_handler.executeAsync(config);
        QTimer::singleShot(kInitialCompletionCheckMs, this, &RestController::checkRequest);
    } catch (const Error& e) {
        m_isLoading = false;
        emit loadingChanged();
        emit errorOccurred(QString::fromStdString(e.what()));
    } catch (const std::exception& e) {
        m_isLoading = false;
        emit loadingChanged();
        emit errorOccurred(QString("Error: %1").arg(e.what()));
    }
}

void RestController::cancelRequest() {
    if (!m_isLoading) {
        return;
    }
    m_handler.cancel();
    m_isLoading = false;
    emit loadingChanged();
}

void RestController::exportResponse(const QString& format) {
    if (!m_lastResponse.contains("body") || m_lastResponse["body"].toString().isEmpty()) {
        emit errorOccurred("No response to export");
        return;
    }
    emit exportRequested(format, m_lastResponse);
}

void RestController::saveResponseToFile(const QString& filePath, const QString& format,
                                        const QVariantMap& response) {
    QFile file(filePath);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text)) {
        emit errorOccurred("Failed to open file for writing");
        return;
    }

    QTextStream out(&file);
    if (format == "JSON") {
        out << response["body"].toString();
    } else if (format == "CSV") {
        try {
            const auto json = nlohmann::json::parse(toStdString(response["body"].toString()));
            if (json.is_array() && !json.empty() && json[0].is_object()) {
                bool first = true;
                for (const auto& [key, value] : json[0].items()) {
                    if (!first) {
                        out << ",";
                    }
                    out << QString::fromStdString(key);
                    first = false;
                }
                out << "\n";

                for (const auto& item : json) {
                    first = true;
                    for (const auto& [_, value] : item.items()) {
                        if (!first) {
                            out << ",";
                        }
                        out << QString::fromStdString(value.dump());
                        first = false;
                    }
                    out << "\n";
                }
            }
        } catch (const std::exception&) {
            emit errorOccurred("Failed to parse JSON for CSV export");
        }
    } else if (format == "HTML") {
        out << "<!DOCTYPE html>\n<html>\n<head>\n";
        out << "<title>FlowDriver Response</title>\n";
        out << "<style>body{font-family:sans-serif;margin:20px}pre{background:#f5f5f5;padding:10px;border-radius:5px}</style>\n";
        out << "</head>\n<body>\n";
        out << "<h1>Response</h1>\n";
        out << "<h2>Status: " << response["statusCode"].toInt() << "</h2>\n";
        out << "<h3>Headers:</h3>\n<ul>\n";
        for (const QVariant& header : response["headers"].toList()) {
            const QVariantMap item = header.toMap();
            out << "<li><strong>" << item["name"].toString() << ":</strong> "
                << item["value"].toString() << "</li>\n";
        }
        out << "</ul>\n<h3>Body:</h3>\n";
        out << "<pre>" << response["body"].toString() << "</pre>\n";
        out << "</body>\n</html>";
    }

    emit exportCompleted();
}

void RestController::applyCertificateProfile(const QVariantMap& profile) {
    try {
        m_handler.configureSsl(toStdString(profile.value("rootCaPath").toString()),
                               profile.value("insecureSkipVerify").toBool());
    } catch (const std::exception& e) {
        emit errorOccurred(QString("Failed to apply REST certificate profile: %1").arg(e.what()));
    }
}

bool RestController::validateRequest(const QString& method, const QString& url) {
    if (url.isEmpty()) {
        emit errorOccurred("URL cannot be empty");
        return false;
    }
    if (!url.startsWith("http://") && !url.startsWith("https://")) {
        emit errorOccurred("URL must start with http:// or https://");
        return false;
    }
    const QStringList validMethods = {"GET", "POST", "PUT", "DELETE", "PATCH", "HEAD", "OPTIONS"};
    if (!validMethods.contains(method)) {
        emit errorOccurred("Invalid HTTP method: " + method);
        return false;
    }
    return true;
}

RequestConfig RestController::prepareConfig(const QString& method, const QString& url,
                                            const QVariantList& headers, const QString& body) {
    RequestConfig config;
    config.method = toStdString(method);
    config.url = toStdString(url);
    config.headers = headersFromVariantList(headers);
    if (!body.isEmpty()) {
        config.body = toStdString(body);
    }
    return config;
}

void RestController::checkRequest() {
    if (!m_currentRequest.valid()) {
        m_isLoading = false;
        emit loadingChanged();
        return;
    }

    if (m_currentRequest.wait_for(std::chrono::milliseconds(0)) != std::future_status::ready) {
        QTimer::singleShot(kPollCompletionMs, this, &RestController::checkRequest);
        return;
    }

    try {
        const RequestResult result = m_currentRequest.get();
        m_lastResponse = resultToVariantMap(result);
        emit responseReceived(m_lastResponse);
    } catch (const std::exception& e) {
        emit errorOccurred(QString("Error: %1").arg(e.what()));
    }

    m_isLoading = false;
    emit loadingChanged();
}

} // namespace flowdriver::ui
