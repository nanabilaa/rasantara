<?php

namespace App\Http\Controllers\Api;


use App\Http\Controllers\Controller;
use App\Http\Resources\FoodLogResource;
use App\Services\FeedService;
use Illuminate\Http\Request;

class FeedController extends Controller
{
    public function __construct(
        protected FeedService $feedService
    ) {}

    public function index(Request $request)
    {
        $feed = $this->feedService->followingFeed(
            $request->user()
        );

        return FoodLogResource::collection($feed);
    }

    public function explore()
    {
        $feed = $this->feedService->explore();

        return FoodLogResource::collection($feed);
    }
}
