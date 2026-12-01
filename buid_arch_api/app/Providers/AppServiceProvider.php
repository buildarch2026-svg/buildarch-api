<?php

namespace App\Providers;

use App\Services\LogOtpDelivery;
use App\Services\OtpDeliveryInterface;
use App\Services\WhatsAppOtpDelivery;
use Illuminate\Support\ServiceProvider;
use InvalidArgumentException;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        $this->app->bind(OtpDeliveryInterface::class, function ($app): OtpDeliveryInterface {
            return match ($app['config']->get('services.otp_delivery_driver')) {
                'log' => new LogOtpDelivery,
                'whatsapp' => new WhatsAppOtpDelivery,
                default => throw new InvalidArgumentException(
                    'OTP_DELIVERY_DRIVER must be either "log" or "whatsapp".',
                ),
            };
        });
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        //
    }
}
