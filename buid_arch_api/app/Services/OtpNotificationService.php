<?php

namespace App\Services;

class OtpNotificationService
{
    public function __construct(
        private readonly OtpDeliveryInterface $delivery,
    ) {}

    public function send(string $phoneNumber, string $code): void
    {
        $this->delivery->deliver($phoneNumber, $code);
    }
}
