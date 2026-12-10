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
        return FoodLogResource::collection(
            $this->feedService->followingFeed($request->user())
        );
    }

    public function explore()
    {
        return FoodLogResource::collection(
            $this->feedService->explore()
        );
    }
}
