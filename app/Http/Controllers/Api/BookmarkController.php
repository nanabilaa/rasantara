<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\FoodLogResource;
use App\Models\Bookmark;
use App\Models\FoodLog;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class BookmarkController extends Controller
{
    /**
     * GET /api/bookmarks
     * Menampilkan koleksi postingan kuliner yang disimpan pengguna.
     */
    public function index(Request $request)
    {
        $user = $request->user();

        $logs = FoodLog::query()
            ->join('bookmarks', 'food_logs.id', '=', 'bookmarks.food_log_id')
            ->where('bookmarks.user_id', $user->id)
            ->where(function ($query) use ($user) {
                $query->where('food_logs.visibility', 'public')
                    ->orWhere('food_logs.user_id', $user->id);
            })
            ->select('food_logs.*')
            ->with('user:id,name,username,avatar_path,updated_at')
            ->withCount('likes')
            ->orderByDesc('bookmarks.created_at')
            ->paginate(10);

        return FoodLogResource::collection($logs);
    }

    /**
     * POST /api/food-logs/{foodLog}/bookmark
     * Menyimpan postingan ke bookmark.
     */
    public function store(Request $request, FoodLog $foodLog): JsonResponse
    {
        abort_unless(
            $foodLog->visibility === 'public'
            || $foodLog->user_id === $request->user()->id,
            404
        );

        $bookmark = Bookmark::firstOrCreate([
            'user_id' => $request->user()->id,
            'food_log_id' => $foodLog->id,
        ]);

        return response()->json([
            'message' => $bookmark->wasRecentlyCreated
                ? 'Postingan disimpan ke bookmark.'
                : 'Postingan sudah ada di bookmark.',
            'bookmarked' => true,
        ]);
    }

    /**
     * DELETE /api/food-logs/{foodLog}/bookmark
     * Menghapus postingan dari bookmark.
     */
    public function destroy(Request $request, FoodLog $foodLog): JsonResponse
    {
        abort_unless(
            $foodLog->visibility === 'public'
            || $foodLog->user_id === $request->user()->id,
            404
        );

        $deleted = Bookmark::where('user_id', $request->user()->id)
            ->where('food_log_id', $foodLog->id)
            ->delete() > 0;

        return response()->json([
            'message' => $deleted
                ? 'Postingan dihapus dari bookmark.'
                : 'Postingan belum ada di bookmark.',
            'bookmarked' => false,
        ]);
    }
}
