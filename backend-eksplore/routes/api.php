<?php

use App\Http\Controllers\Api\DestinasiController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

// Destinasi: GET /api/destinasi, POST /api/destinasi,
// GET/PUT/PATCH/DELETE /api/destinasi/{destinasi}
Route::apiResource('destinasi', DestinasiController::class)
    ->parameters(['destinasi' => 'destinasi']);

Route::get('/user', function (Request $request) {
    return $request->user();
})->middleware('auth:sanctum');
