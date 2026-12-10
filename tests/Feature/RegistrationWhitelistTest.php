<?php

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

beforeEach(function () {
    config(['rasantara.allowed_registration_emails' => [
        'nabila@rasantara.com',
        'ida@rasantara.com',
        'tania@rasantara.com',
        'sunny@rasantara.com',
    ]]);
});

function validMemberPayload(string $email): array
{
    return [
        'name' => 'Anggota Kelompok',
        'username' => 'anggota_' . substr(sha1($email), 0, 8),
        'email' => $email,
        'password' => 'Rasantara123!',
        'password_confirmation' => 'Rasantara123!',
    ];
}

test('whitelisted member can register and receives an individual token', function () {
    $response = $this->postJson('/api/register', validMemberPayload('nabila@rasantara.com'));

    $response->assertCreated()->assertJsonStructure(['user' => ['id', 'email'], 'token']);
    $this->assertDatabaseHas('users', ['email' => 'nabila@rasantara.com']);
});

test('email outside member whitelist cannot register', function () {
    $response = $this->postJson('/api/register', validMemberPayload('outsider@example.com'));

    $response->assertUnprocessable()->assertJsonValidationErrors('email');
    expect(User::where('email', 'outsider@example.com')->exists())->toBeFalse();
});

test('whitelist email matching is case insensitive after normalization', function () {
    $response = $this->postJson('/api/register', validMemberPayload('  Nabila@Rasantara.com  '));

    $response->assertCreated();
    $this->assertDatabaseHas('users', ['email' => 'nabila@rasantara.com']);
});
