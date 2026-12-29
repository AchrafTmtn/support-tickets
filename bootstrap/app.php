<?php

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        // Trust reverse proxies so HTTPS URLs are generated correctly behind them:
        // - localhost by default (cloudflared / ngrok / local proxy)
        // - TRUSTED_PROXIES env var when set (e.g. "*" on Render, Railway, ...)
        $trustedProxies = getenv('TRUSTED_PROXIES');

        if (! is_string($trustedProxies) || $trustedProxies === '') {
            $trustedProxies = ['127.0.0.1', '::1'];
        }

        $middleware->trustProxies(at: $trustedProxies);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );
    })->create();
