<?php

namespace App\Services;

use App\Models\FoodLog;
use App\Models\Like;
use App\Models\User;

class LikeService
{
    public function __construct(
        protected NotificationService $notificationService
    ) {}

    public function like(
        User $user,
        FoodLog $foodLog
    ): bool {
        $like = Like::firstOrCreate([
            'user_id' => $user->id,
            'food_log_id' => $foodLog->id,
        ]);

        if ($like->wasRecentlyCreated) {
            $this->notificationService->notifyLike(
                $user,
                $foodLog
            );
        }

        return $like->wasRecentlyCreated;
    }

    public function unlike(
        User $user,
        FoodLog $foodLog
    ): bool {
        return Like::where('user_id', $user->id)
            ->where('food_log_id', $foodLog->id)
            ->delete() > 0;
    }

    public function count(FoodLog $foodLog): int
    {
        return $foodLog->likes()->count();
    }

    public function isLiked(
        User $user,
        FoodLog $foodLog
    ): bool {
        return $user->likes()
            ->where('food_log_id', $foodLog->id)
            ->exists();
    }
}

