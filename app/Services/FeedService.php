<?php

namespace App\Services;

use App\Models\FoodLog;
use App\Models\User;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;

class FeedService
{
    public function followingFeed(
        User $user
    ): LengthAwarePaginator {
        return FoodLog::with('user:id,name,username,avatar_path,updated_at')->withCount('likes')
            ->where('visibility', 'public')
            ->where(function ($query) use ($user) {
                $query->where('user_id', $user->id)
                    ->orWhereIn(
                        'user_id',
                        $user->following()->select('users.id')
                    );
            })
            ->latest('created_at')
            ->paginate(10);
    }

    public function explore(): LengthAwarePaginator
    {
        return FoodLog::with('user:id,name,username,avatar_path,updated_at')->withCount('likes')
            ->where('visibility', 'public')
            ->latest('created_at')
            ->paginate(10);
    }
}
