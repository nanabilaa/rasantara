<?php

namespace App\Http\Requests\FoodLog;

use Illuminate\Foundation\Http\FormRequest;

class UpdateFoodLogRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'food_name' => [
                'sometimes',
                'required',
                'string',
                'max:255',
            ],
            'place_name' => [
                'sometimes',
                'nullable',
                'string',
                'max:255',
            ],
            'eaten_at' => [
                'sometimes',
                'required',
                'date',
            ],
            'rating' => [
                'sometimes',
                'required',
                'numeric',
                'min:1',
                'max:5',
            ],
            'review' => [
                'sometimes',
                'nullable',
                'string',
            ],
            'photo' => [
                'sometimes',
                'nullable',
                'image',
                'mimes:jpg,jpeg,png,webp',
                'max:5120',
            ],
            'visibility' => [
                'sometimes',
                'required',
                'in:public,private',
            ],
            'hashtags' => [
                'sometimes',
                'nullable',
                'array',
            ],
            'hashtags.*' => [
                'string',
                'max:50',
            ],
        ];
    }
}
