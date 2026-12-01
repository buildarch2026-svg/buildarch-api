<?php

namespace App\Services;

interface OtpDeliveryInterface
{
    public function deliver(string $phoneNumber, string $code): void;
}
