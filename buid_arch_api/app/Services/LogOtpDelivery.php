<?php

namespace App\Services;

use Illuminate\Support\Facades\Log;

class LogOtpDelivery implements OtpDeliveryInterface
{
    public function deliver(string $phoneNumber, string $code): void
    {
        Log::info('OTP delivery via configured log driver', [
            'phone_suffix' => substr($phoneNumber, -4),
            'code' => $code,
        ]);
    }
}
