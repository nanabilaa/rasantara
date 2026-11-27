<?php

namespace Database\Factories;

use App\Models\Comment;
use App\Models\FoodLog;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

class CommentFactory extends Factory
{
    protected $model = Comment::class;

    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'food_log_id' => FoodLog::factory(),
            'content' => fake()->sentence(),
        ];
    }
}
