<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

test('user can register successfully', function () {
    $response = $this->postJson('/api/register', [
        'name' => 'Test User',
        'username' => 'testuser',
        'email' => 'newuser@example.com',
        'password' => 'password123',
        'password_confirmation' => 'password123',
    ]);

    $response->assertCreated()
        ->assertJsonStructure([
            'message',
            'user',
            'token',
        ]);

    $this->assertDatabaseHas('users', [
        'email' => 'newuser@example.com',
        'username' => 'testuser',
    ]);
});

test('registration rejects duplicate email', function () {
    User::factory()->create([
        'email' => 'existing@example.com',
    ]);

    $response = $this->postJson('/api/register', [
        'name' => 'Another User',
        'username' => 'anotheruser',
        'email' => 'existing@example.com',
        'password' => 'password123',
        'password_confirmation' => 'password123',
    ]);

    $response->assertUnprocessable()
        ->assertJsonValidationErrors('email');
});

test('registration rejects duplicate username', function () {
    User::factory()->create([
        'username' => 'existinguser',
    ]);

    $response = $this->postJson('/api/register', [
        'name' => 'Another User',
        'username' => 'existinguser',
        'email' => 'another@example.com',
        'password' => 'password123',
        'password_confirmation' => 'password123',
    ]);

    $response->assertUnprocessable()
        ->assertJsonValidationErrors('username');
});

test('user can login successfully', function () {
    $user = User::factory()->create([
        'email' => 'login@example.com',
        'password' => 'password123',
    ]);

    $response = $this->postJson('/api/login', [
        'email' => 'login@example.com',
        'password' => 'password123',
    ]);

    $response->assertOk()
        ->assertJsonStructure(['message', 'user', 'token']);
});

test('login rejects incorrect password', function () {
    User::factory()->create([
        'email' => 'login@example.com',
        'password' => 'password123',
    ]);

    $response = $this->postJson('/api/login', [
        'email' => 'login@example.com',
        'password' => 'wrongpassword',
    ]);

    $response->assertUnprocessable()
        ->assertJsonValidationErrors('email');
});

test('authenticated user can access profile', function () {
    $user = User::factory()->create();

    $response = $this->actingAs($user, 'sanctum')
        ->getJson('/api/me');

    $response->assertOk()
        ->assertJsonPath('user.id', $user->id);
});

test('authenticated user can logout', function () {
    $user = User::factory()->create();

    $token = $user->createToken('test-token')->plainTextToken;

    $response = $this->withToken($token)
        ->postJson('/api/logout');

    $response->assertOk()
        ->assertJsonPath('message', 'Logout berhasil');
});

test('logout revokes current token', function () {
    $user = User::factory()->create([
        'email' => 'login@example.com',
        'password' => 'password123',
    ]);

    // Login first to get a token
    $loginResponse = $this->postJson('/api/login', [
        'email' => 'login@example.com',
        'password' => 'password123',
    ]);

    $loginResponse->assertOk();

    $token = $loginResponse->json('token');

    // Use the token to logout
    $this->withToken($token)
        ->postJson('/api/logout')
        ->assertOk();

    $this->assertDatabaseCount('personal_access_tokens', 0);

    // Clear cached auth guard state so the next request re-authenticates the token
    app('auth')->forgetGuards();

    // Using the revoked token should be unauthorized
    $this->withToken($token)
        ->getJson('/api/me')
        ->assertUnauthorized();
});
