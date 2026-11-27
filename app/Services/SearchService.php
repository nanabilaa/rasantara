<?php

namespace App\Services;

use App\Models\FoodLog;
use App\Models\User;

class SearchService
{
    // Search users by name or username
    public function searchUsers(string $keyword)
    {
        return User::query()
            ->where(function ($query) use ($keyword) {
                $query->where('name', 'like', "%{$keyword}%")
                    ->orWhere('username', 'like', "%{$keyword}%");
            })
            ->select('id', 'name', 'username')
            ->latest()
            ->paginate(10);
    }

    // Search public food logs
    public function searchFoodLogs(string $keyword)
    {
        return FoodLog::query()
            ->where('visibility', 'public')
            ->where(function ($query) use ($keyword) {
                $query->where('food_name', 'like', "%{$keyword}%")
                    ->orWhere('place_name', 'like', "%{$keyword}%");
            })
            ->with('user:id,name,username')
            ->withCount('likes')
            ->withCount('comments')
            ->latest()
            ->paginate(10);
    }
}
