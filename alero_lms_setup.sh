#!/bin/bash

echo "🚀 Creating ALERO LMS project structure..."

BASE="alero-lms"

# Create directories
mkdir -p $BASE/backend/{alero,accounts,courses,assignments,progress,blog,certificates,payments,licensing,whatsapp_bot}
mkdir -p $BASE/mobile/alero_mobile/lib/{screens,services,models}
mkdir -p $BASE/docs
mkdir -p $BASE/docker
mkdir -p $BASE/LICENSES

# ---------------- BACKEND ----------------

cat > $BASE/backend/alero/__init__.py <<EOF
# ALERO core package
EOF

cat > $BASE/backend/alero/settings.py <<EOF
import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
SECRET_KEY = "change-me"
DEBUG = True
ALLOWED_HOSTS = ["*"]

INSTALLED_APPS = [
    "django.contrib.admin",
    "django.contrib.auth",
    "django.contrib.contenttypes",
    "django.contrib.sessions",
    "django.contrib.messages",
    "django.contrib.staticfiles",
    "rest_framework",
    "accounts",
    "courses",
    "assignments",
    "progress",
    "blog",
    "certificates",
    "payments",
    "licensing",
]

MIDDLEWARE = [
    "django.middleware.security.SecurityMiddleware",
    "django.contrib.sessions.middleware.SessionMiddleware",
    "django.middleware.common.CommonMiddleware",
    "django.middleware.csrf.CsrfViewMiddleware",
    "django.contrib.auth.middleware.AuthenticationMiddleware",
    "django.contrib.messages.middleware.MessageMiddleware",
    "django.middleware.clickjacking.XFrameOptionsMiddleware",
    "alero.middleware.ProFeatureMiddleware",
]

ROOT_URLCONF = "alero.urls"
DATABASES = {
    "default": {
        "ENGINE": "django.db.backends.sqlite3",
        "NAME": BASE_DIR / "db.sqlite3",
    }
}

AUTH_USER_MODEL = "accounts.User"
STATIC_URL = "/static/"
EOF

cat > $BASE/backend/alero/urls.py <<EOF
from django.contrib import admin
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from courses.api import CourseViewSet

router = DefaultRouter()
router.register("courses", CourseViewSet)

urlpatterns = [
    path("admin/", admin.site.urls),
    path("api/", include(router.urls)),
]
EOF

cat > $BASE/backend/alero/middleware.py <<EOF
from datetime import date
from django.core.exceptions import PermissionDenied
from licensing.models import ProLicense

class ProFeatureMiddleware:
    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        if request.path.startswith("/api/pro/"):
            lic = ProLicense.objects.filter(active=True).first()
            if not lic or lic.expires_at < date.today():
                raise PermissionDenied("ALERO Pro license required")
        return self.get_response(request)
EOF

# ---------------- ACCOUNTS ----------------
cat > $BASE/backend/accounts/models.py <<EOF
from django.contrib.auth.models import AbstractUser
from django.db import models

class User(AbstractUser):
    ROLE_CHOICES = (
        ("student", "Student"),
        ("instructor", "Instructor"),
        ("admin", "Admin"),
    )
    role = models.CharField(max_length=20, choices=ROLE_CHOICES)
    institution = models.CharField(max_length=255, blank=True, null=True)
EOF

# ---------------- COURSES ----------------
cat > $BASE/backend/courses/models.py <<EOF
from django.db import models
from accounts.models import User

class Course(models.Model):
    title = models.CharField(max_length=255)
    description = models.TextField()
    instructor = models.ForeignKey(User, on_delete=models.CASCADE)
    created_at = models.DateTimeField(auto_now_add=True)

class Lesson(models.Model):
    course = models.ForeignKey(Course, related_name="lessons", on_delete=models.CASCADE)
    title = models.CharField(max_length=255)
    content = models.TextField()
    order = models.PositiveIntegerField()
EOF

cat > $BASE/backend/courses/api.py <<EOF
from rest_framework.viewsets import ModelViewSet
from .models import Course
from .serializers import CourseSerializer

class CourseViewSet(ModelViewSet):
    queryset = Course.objects.all()
    serializer_class = CourseSerializer
EOF

cat > $BASE/backend/courses/serializers.py <<EOF
from rest_framework import serializers
from .models import Course, Lesson

class LessonSerializer(serializers.ModelSerializer):
    class Meta:
        model = Lesson
        fields = "__all__"

class CourseSerializer(serializers.ModelSerializer):
    lessons = LessonSerializer(many=True, read_only=True)

    class Meta:
        model = Course
        fields = "__all__"
EOF

# ---------------- BLOG ----------------
cat > $BASE/backend/blog/models.py <<EOF
from django.db import models
from accounts.models import User

class Post(models.Model):
    author = models.ForeignKey(User, on_delete=models.CASCADE)
    title = models.CharField(max_length=255, db_index=True)
    content = models.TextField()
    created_at = models.DateTimeField(auto_now_add=True)

class Comment(models.Model):
    post = models.ForeignKey(Post, related_name="comments", on_delete=models.CASCADE)
    user = models.ForeignKey(User, on_delete=models.CASCADE)
    content = models.TextField()
    created_at = models.DateTimeField(auto_now_add=True)
EOF

# ---------------- LICENSE ----------------
cat > $BASE/backend/licensing/models.py <<EOF
import uuid
from django.db import models

class ProLicense(models.Model):
    institution = models.CharField(max_length=255)
    license_key = models.UUIDField(default=uuid.uuid4, unique=True)
    expires_at = models.DateField()
    active = models.BooleanField(default=True)
EOF

# ---------------- MOBILE ----------------
cat > $BASE/mobile/alero_mobile/lib/main.dart <<EOF
import 'package:flutter/material.dart';

void main() {
  runApp(const AleroApp());
}

class AleroApp extends StatelessWidget {
  const AleroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ALERO LMS',
      home: Scaffold(
        appBar: AppBar(title: const Text('ALERO LMS')),
        body: const Center(child: Text('Welcome to ALERO')),
      ),
    );
  }
}
EOF

# ---------------- DOCS ----------------
cat > $BASE/docs/README.md <<EOF
# ALERO LMS Documentation

This folder contains installation, legal, pricing, and deployment documents.
EOF

# ---------------- LICENSES ----------------
cat > $BASE/LICENSES/LICENSE-MIT <<EOF
MIT License

Copyright (c)
Permission is hereby granted, free of charge, to any person obtaining a copy...
EOF

cat > $BASE/LICENSES/LICENSE-PRO <<EOF
ALERO PRO COMMERCIAL LICENSE

Redistribution prohibited without written consent.
EOF

echo "✅ ALERO LMS created successfully!"
echo "📦 You can now zip the 'alero-lms' folder."
