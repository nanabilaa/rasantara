<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\FoodLogResource;
use App\Models\FoodLog;
use App\Models\Hashtag;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class HashtagController extends Controller
{
    private const DEFAULT_HASHTAGS = [
        'StreetFood',
        'KulinerIndonesia',
        'DessertLovers',
    ];

    /**
     * GET /api/hashtags
     * Menampilkan daftar hashtag kuliner populer beserta jumlah postingan publik.
     */
    public function index(): JsonResponse
    {
        $existing = Hashtag::query()
            ->withCount([
                'foodLogs as posts_count' => fn ($q) => $q->where('visibility', 'public'),
            ])
            ->orderByDesc('posts_count')
            ->get();

        $byKey = [];
        foreach (self::DEFAULT_HASHTAGS as $tag) {
            $byKey[strtolower($tag)] = [
                'name' => strtolower($tag),
                'display_name' => $tag,
                'posts_count' => 0,
            ];
        }

        foreach ($existing as $item) {
            $byKey[$item->name] = [
                'name' => $item->name,
                'display_name' => $item->display_name,
                'posts_count' => (int) $item->posts_count,
            ];
        }

        return response()->json([
            'data' => array_values($byKey),
        ]);
    }

    /**
     * GET /api/hashtags/{tag}/food-logs
     * Menjelajah postingan kuliner publik berdasarkan hashtag.
     */
    public function foodLogs(Request $request, string $tag)
    {
        $normalized = strtolower(ltrim(trim($tag), '#'));

        $logs = FoodLog::query()
            ->where('visibility', 'public')
            ->whereHas('hashtags', fn ($q) => $q->where('name', $normalized))
            ->with([
                'user:id,name,username,avatar_path,updated_at',
                'hashtags',
            ])
            ->withCount('likes')
            ->latest()
            ->paginate(10);

        return FoodLogResource::collection($logs);
    }
}
