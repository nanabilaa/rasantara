
<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CommentController;
use App\Http\Controllers\Api\FeedController;
use App\Http\Controllers\Api\FollowController;
use App\Http\Controllers\Api\FoodLogController;
use App\Http\Controllers\Api\LikeController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\SearchController;
use Illuminate\Support\Facades\Route;

// Public Routes
Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);

// Protected Routes
Route::middleware('auth:sanctum')->group(function () {

    // Notification API
    Route::get('/notifications', [
        NotificationController::class,
        'index',
    ]);

    Route::get('/notifications/unread-count', [
        NotificationController::class,
        'unreadCount',
    ]);
    Route::get(
        '/food-logs/{foodLog}/photo',
        [FoodLogController::class, 'photo']
    );

    Route::patch('/notifications/read-all', [
        NotificationController::class,
        'markAllAsRead',
    ]);

    Route::patch('/notifications/{id}/read', [
        NotificationController::class,
        'markAsRead',
    ]);

    Route::delete('/notifications/{id}', [
        NotificationController::class,
        'destroy',
    ]);

    // Authentication
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/me', [AuthController::class, 'me']);

    // Food Logs
    Route::apiResource('food-logs', FoodLogController::class);

    // Follow System
    Route::post('/users/{user}/follow', [FollowController::class, 'follow']);
    Route::delete('/users/{user}/follow', [FollowController::class, 'unfollow']);

    Route::get('/users/{user}/followers', [FollowController::class, 'followers']);
    Route::get('/users/{user}/following', [FollowController::class, 'following']);

    // Social Feed & Explore
    Route::get('/feed', [FeedController::class, 'index']);
    Route::get('/explore/food-logs', [FeedController::class, 'explore']);

    // Like System
    Route::post('/food-logs/{foodLog}/like', [LikeController::class, 'like']);
    Route::delete('/food-logs/{foodLog}/like', [LikeController::class, 'unlike']);

    // Comment System
    Route::get('/food-logs/{foodLog}/comments', [CommentController::class, 'index']);
    Route::post('/food-logs/{foodLog}/comments', [CommentController::class, 'store']);

    Route::put('/comments/{comment}', [CommentController::class, 'update']);
    Route::delete('/comments/{comment}', [CommentController::class, 'destroy']);

    // Search & Discovery
    Route::get('/search/users', [SearchController::class, 'users']);
    Route::get('/search/food-logs', [SearchController::class, 'foodLogs']);

});
