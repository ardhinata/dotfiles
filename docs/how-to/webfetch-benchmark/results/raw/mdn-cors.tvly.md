# https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CORS

* [Skip to search](#mdn-search)

Toggle sidebar 

1. [Web](/en-US/docs/Web)
2. [HTTP](/en-US/docs/Web/HTTP)
3. [Guides](/en-US/docs/Web/HTTP/Guides)
4. [Cross-Origin Resource Sharing (CORS)](/en-US/docs/Web/HTTP/Guides/CORS)

Remember language   Learn more

* [Deutsch](/de/docs/Web/HTTP/Guides/CORS)
* [English (US)](/en-US/docs/Web/HTTP/Guides/CORS)
* [Español](/es/docs/Web/HTTP/Guides/CORS)
* [Français](/fr/docs/Web/HTTP/Guides/CORS)
* [日本語](/ja/docs/Web/HTTP/Guides/CORS)
* [한국어](/ko/docs/Web/HTTP/Guides/CORS)
* [Português (do Brasil)](/pt-BR/docs/Web/HTTP/Guides/CORS)
* [Русский](/ru/docs/Web/HTTP/Guides/CORS)
* [中文 (简体)](/zh-CN/docs/Web/HTTP/Guides/CORS)
* [正體中文 (繁體)](/zh-TW/docs/Web/HTTP/Guides/CORS)

# Cross-Origin Resource Sharing (CORS)

Baseline

Widely available

This feature is well established and works across many devices and browser versions. It’s been available across browsers since July 2015.

* [See full compatibility](#browser_compatibility)
* [Learn more](/en-US/docs/Glossary/Baseline/Compatibility)

**Cross-Origin Resource Sharing** ([CORS](/en-US/docs/Glossary/CORS)) is an [HTTP](/en-US/docs/Glossary/HTTP)-header based mechanism that allows a server to indicate any [origins](/en-US/docs/Glossary/Origin) (domain, scheme, or port) other than its own from which a browser should permit loading resources. CORS also relies on a mechanism by which browsers make a "preflight" request to the server hosting the cross-origin resource, in order to check that the server will permit the actual request. In that preflight, the browser sends headers that indicate the HTTP method and headers that will be used in the actual request.

An example of a cross-origin request: the front-end JavaScript code served from `https://domain-a.com` uses [`fetch()`](/en-US/docs/Web/API/Window/fetch "fetch()") to make a request for `https://domain-b.com/data.json`.

For security reasons, browsers restrict cross-origin HTTP requests initiated from scripts. For example, `fetch()` and [`XMLHttpRequest`](/en-US/docs/Web/API/XMLHttpRequest) follow the [same-origin policy](/en-US/docs/Web/Security/Defenses/Same-origin_policy). This means that a web application using those APIs can only request resources from the same origin the application was loaded from unless the response from other origins includes the right CORS headers.

The CORS mechanism supports secure cross-origin requests and data transfers between browsers and servers. Browsers use CORS in APIs such as `fetch()` or `XMLHttpRequest` to mitigate the risks of cross-origin HTTP requests.

## [What requests use CORS?](#what_requests_use_cors)

The [cross-origin sharing standard](https://fetch.spec.whatwg.org/#http-cors-protocol "External link (opens in new tab)") can enable cross-origin HTTP requests for cases such as:

* HTML:
  + Resources fetched by HTML elements with the [`crossorigin`](/en-US/docs/Web/HTML/Reference/Attributes/crossorigin) attribute, such as `![]()`
  + [JavaScript modules](/en-US/docs/Web/JavaScript/Guide/Modules) loaded using

