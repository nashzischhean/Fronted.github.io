<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>{{ $job->title }} | JobConnect Cambodia</title>
<meta name="description" content="{{ \Illuminate\Support\Str::limit(strip_tags($job->description), 180) }}">
<meta property="og:type" content="website"><meta property="og:title" content="{{ $job->title }} | {{ $job->company->name }}">
<meta property="og:description" content="{{ \Illuminate\Support\Str::limit(strip_tags($job->description), 180) }}"><meta property="og:url" content="{{ $job->share_url }}">
<style>body{font:16px system-ui;max-width:760px;margin:40px auto;padding:0 20px;color:#17243b}h1{margin-bottom:8px}p{white-space:pre-wrap;line-height:1.6}.badge{color:#555}</style></head>
<body><a href="/">JobConnect Cambodia</a><h1>{{ $job->title }}</h1><div class="badge">{{ $job->company->name }} ? {{ $job->location }} ? {{ $job->status }}</div><h2>Job description</h2><p>{{ $job->description }}</p>@if($job->requirements)<h2>Requirements</h2><p>{{ $job->requirements }}</p>@endif<p>To apply, sign in or create a job seeker account in the JobConnect app.</p></body></html>