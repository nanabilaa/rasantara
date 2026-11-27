<?php

namespace Database\Factories;

use App\Models\FoodLog;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<FoodLog> */
class FoodLogFactory extends Factory
{
    protected $model = FoodLog::class;

    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'food_name' => fake()->randomElement(['Soto Kudus', 'Gudeg', 'Rawon', 'Pempek', 'Rendang']),
            'place_name' => fake()->company(),
            'eaten_at' => fake()->date(),
            'rating' => fake()->randomFloat(1, 1, 5),
            'review' => fake()->optional()->paragraph(),
            'photo_path' => null,
            'visibility' => fake()->randomElement(['public', 'private']),
        ];
    }

    public function public(): static
    {
        return $this->state(fn () => ['visibility' => 'public']);
    }

    public function private(): static
    {
        return $this->state(fn () => ['visibility' => 'private']);
    }
}
