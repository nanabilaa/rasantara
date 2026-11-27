<?php

namespace Database\Seeders;

use App\Models\FoodLog;
use App\Models\User;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    public function run(): void
    {
        $nabila = User::updateOrCreate(
            ['email' => 'nabila@example.com'],
            [
                'name' => 'Nabila Kartika',
                'username' => 'nabila_kartika',
                'password' => Hash::make('password'),
            ]
        );

        $demoUser = User::updateOrCreate(
            ['email' => 'jelajah@example.com'],
            [
                'name' => 'Pengguna Jelajah',
                'username' => 'pengguna_jelajah',
                'password' => Hash::make('password'),
            ]
        );

        FoodLog::factory()->count(3)->for($nabila)->public()->create();
        FoodLog::factory()->count(2)->for($nabila)->private()->create();
        FoodLog::factory()->count(2)->for($demoUser)->public()->create();

        $nabila->following()->syncWithoutDetaching([$demoUser->id]);
    }
}
